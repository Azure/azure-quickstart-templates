const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const { assertEquivalentTemplates } = require('./compare-arm-templates.cjs');

const DEPENDENCIES_OUTPUT = '__migrationDependencies';

function parseExactJson(text) {
  return JSON.parse(text, (_key, value, context) => {
    if (typeof value === 'number' && JSON.stringify(value) !== context?.source) {
      throw new Error('Snapshot proof requires lossless JSON numbers.');
    }
    return value;
  });
}

function addDependencyProof(template) {
  assert.ok(Array.isArray(template.resources), 'Snapshot proof requires an ARM resource array.');
  assert.ok(!template.outputs?.[DEPENDENCIES_OUTPUT], 'Reserved migration output already exists.');
  const dependencies = [];
  function visit(resource, parent) {
    for (const field of ['copy', 'condition', 'scope']) {
      assert.ok(!(field in resource), `Snapshot proof does not support resource ${field}.`);
    }
    assert.notEqual(resource.type.toLowerCase(), 'microsoft.resources/deployments',
      'Snapshot proof does not support nested deployments.');
    const expression = value => value.startsWith('[') && !value.startsWith('[[')
      ? value.slice(1, -1) : `'${value.replaceAll("'", "''")}'`;
    const type = parent ? `${parent.type}/${resource.type}` : resource.type;
    const name = parent
      ? `[concat(${expression(parent.name)}, '/', ${expression(resource.name)})]`
      : resource.name;
    dependencies.push({
      type,
      name,
      dependsOn: resource.dependsOn ?? []
    });
    for (const child of resource.resources ?? []) visit(child, { type, name });
  }
  for (const resource of template.resources) visit(resource);
  return {
    ...template,
    outputs: {
      ...template.outputs,
      [DEPENDENCIES_OUTPUT]: { type: 'array', value: dependencies }
    }
  };
}

function assertComparableContracts(original, compiled) {
  const resourceGroupSchemas = [
    'https://schema.management.azure.com/schemas/2015-01-01/deploymentTemplate.json#',
    'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#'
  ];
  const supportedFields = new Set([
    '$schema', 'contentVersion', 'metadata', 'parameters', 'functions', 'variables', 'resources', 'outputs'
  ]);
  for (const template of [original, compiled]) {
    assert.ok(resourceGroupSchemas.includes(template.$schema), 'Unsupported deployment scope/schema.');
    for (const key of Object.keys(template)) {
      assert.ok(supportedFields.has(key), `Unsupported top-level template field: ${key}`);
    }
  }
  assertEquivalentTemplates(JSON.stringify(original.metadata ? { metadata: original.metadata } : {}),
    JSON.stringify(compiled.metadata ? { metadata: compiled.metadata } : {}));
  assert.deepStrictEqual(compiled.parameters ?? {}, original.parameters ?? {},
    'Parameter contracts differ.');
  assert.deepStrictEqual(compiled.functions ?? [], original.functions ?? [],
    'Template functions differ.');
  assert.equal(compiled.contentVersion, original.contentVersion, 'Content versions differ.');
  const outputContracts = template => Object.fromEntries(
    Object.entries(template.outputs ?? {}).map(([name, output]) => {
      const { value, ...contract } = output;
      return [name, contract];
    })
  );
  assert.deepStrictEqual(outputContracts(compiled), outputContracts(original),
    'Output contracts differ.');
}

function assertFullyEvaluated(snapshot) {
  assert.deepStrictEqual(snapshot.diagnostics, [], 'Snapshot evaluation produced diagnostics.');
  function visit(value) {
    if (typeof value === 'string') {
      assert.ok(!/^\[.*\]$/s.test(value), `Snapshot contains an unresolved or ambiguous expression: ${value}`);
    } else if (value && typeof value === 'object') {
      for (const child of Object.values(value)) visit(child);
    }
  }
  visit(snapshot);
}

function prepareSnapshotTemplates(original, compiled, cases, syntheticSecureParameters = []) {
  assertComparableContracts(original, compiled);
  const secureParameters = Object.entries(original.parameters ?? {})
    .filter(([, parameter]) => ['securestring', 'secureobject'].includes(parameter.type.toLowerCase()));
  assert.ok(Array.isArray(syntheticSecureParameters) &&
    syntheticSecureParameters.every(name => typeof name === 'string'),
    'syntheticSecureParameters must be an array of parameter names.');
  assert.equal(new Set(syntheticSecureParameters).size, syntheticSecureParameters.length,
    'syntheticSecureParameters must not contain duplicates.');
  assert.deepStrictEqual([...syntheticSecureParameters].sort(), secureParameters.map(([name]) => name).sort(),
    'Declare every secure parameter, and no others, in syntheticSecureParameters; use synthetic values only.');
  for (const scenario of cases) {
    for (const [name, parameter] of secureParameters) {
      assert.ok(Object.hasOwn(scenario.parameters, name),
        `${scenario.name}: explicitly supply synthetic secure parameter ${name}, even when it has a default.`);
      const value = scenario.parameters[name];
      assert.ok(parameter.type.toLowerCase() === 'securestring'
        ? typeof value === 'string'
        : value !== null && typeof value === 'object' && !Array.isArray(value),
        `${scenario.name}: synthetic secure parameter ${name} has the wrong type.`);
    }
  }
  if (secureParameters.length === 0) return [original, compiled];
  // Native snapshots leave secure inputs unresolved. Only evaluation copies use
  // plain types; exact contracts were checked above, and every value is explicit.
  return [original, compiled].map(template => {
    const parameters = { ...template.parameters };
    for (const [name] of secureParameters) {
      const { defaultValue, ...parameter } = parameters[name];
      parameters[name] = { ...parameter, type: parameter.type.toLowerCase().replace('secure', '') };
    }
    return { ...template, parameters };
  });
}

function canonicalizeDependencyProof(snapshot) {
  const result = structuredClone(snapshot);
  // Only the synthetic graph treats edge order as irrelevant. Resource data
  // and user outputs still require exact array order.
  for (const resource of result.outputs[DEPENDENCIES_OUTPUT]) {
    resource.dependsOn.sort();
  }
  return result;
}

function runSnapshotCases(originalPath, compiledPath, casesPath, bicep, createBaselines = false) {
  const original = parseExactJson(fs.readFileSync(originalPath, 'utf8'));
  const compiled = parseExactJson(fs.readFileSync(compiledPath, 'utf8'));
  const { cases, syntheticSecureParameters } = parseExactJson(fs.readFileSync(casesPath, 'utf8'));
  assert.ok(cases.length >= 3, 'At least three simulated cases are required.');
  assert.equal(new Set(cases.map(item => item.name)).size, cases.length, 'Case names must be unique.');
  const [originalSnapshot, compiledSnapshot] = prepareSnapshotTemplates(
    original, compiled, cases, syntheticSecureParameters);
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'arm-snapshots-'));
  try {
    const parametersPath = path.join(directory, 'case.bicepparam');
    const snapshotPath = path.join(directory, 'case.snapshot.json');
    const templatePath = path.join(directory, 'template.json');
    for (const scenario of cases) {
      assert.match(scenario.name, /^[a-z0-9-]+$/, 'Unsafe snapshot case name.');
      const baselinePath = path.join(path.dirname(casesPath), `${scenario.name}.snapshot.json`);
      const parameters = Object.entries(scenario.parameters)
        .map(([name, value]) => `param ${name} = ${toBicepValue(value)}`).join('\n');
      fs.writeFileSync(parametersPath, `using './template.json'\n\n${parameters}\n`);
      const context = scenario.context;
      assert.ok(context.tenantId && context.subscriptionId && context.resourceGroup &&
        context.location && context.deploymentName, 'Explicit simulated context is required.');
      const args = ['snapshot', parametersPath, '--mode', 'overwrite',
        '--tenant-id', context.tenantId, '--subscription-id', context.subscriptionId,
        '--resource-group', context.resourceGroup, '--location', context.location,
        '--deployment-name', context.deploymentName];
      for (const [label, template] of [['original', originalSnapshot], ['compiled', compiledSnapshot]]) {
        fs.writeFileSync(templatePath, JSON.stringify(addDependencyProof(template)));
        const result = spawnSync(bicep, args, { encoding: 'utf8' });
        if (result.error) throw result.error;
        assert.equal(result.status, 0,
          `${scenario.name} (${label}): snapshot failed.\n${result.stdout}\n${result.stderr}`);
        const snapshotText = fs.readFileSync(snapshotPath, 'utf8');
        const snapshot = parseExactJson(snapshotText);
        assertFullyEvaluated(snapshot);
        assert.ok(Array.isArray(snapshot.predictedResources), 'Snapshot has no predicted resource list.');
        assert.equal(snapshot.predictedResources.length, snapshot.outputs[DEPENDENCIES_OUTPUT].length,
          'Snapshot omitted resources; partial prediction cannot prove equivalence.');
        if (label === 'original' && createBaselines) {
          assert.ok(!fs.existsSync(baselinePath), `Refusing to overwrite baseline: ${baselinePath}`);
          fs.writeFileSync(baselinePath, snapshotText);
        }
        const baseline = parseExactJson(fs.readFileSync(baselinePath, 'utf8'));
        assertEquivalentTemplates(JSON.stringify(canonicalizeDependencyProof(baseline)),
          JSON.stringify(canonicalizeDependencyProof(snapshot)));
      }
    }
    console.log(`Snapshot equality passed for ${cases.length} simulated cases, including dependency outputs.`);
  } finally {
    fs.rmSync(directory, { recursive: true, force: true });
  }
}

function toBicepValue(value) {
  if (typeof value === 'string') {
    return "'" + value.replaceAll('\\', '\\\\').replaceAll("'", "\\'").replaceAll('${', '\\${')
      .replaceAll('\r', '\\r').replaceAll('\n', '\\n').replaceAll('\t', '\\t') + "'";
  }
  if (Array.isArray(value)) return '[\n' + value.map(toBicepValue).join('\n') + '\n]';
  if (value && typeof value === 'object') {
    return '{\n' + Object.entries(value)
      .map(([key, child]) => `${toBicepValue(key)}: ${toBicepValue(child)}`).join('\n') + '\n}';
  }
  return JSON.stringify(value);
}

if (require.main === module) {
  try {
    const args = process.argv.slice(2);
    assert.ok(args.length === 4 || (args.length === 5 && args[4] === '--create-baselines'),
      'Usage: node snapshot-arm-equivalence.cjs <original.json> <compiled.json> <cases.json> <bicep> [--create-baselines]');
    runSnapshotCases(...args.slice(0, 4), args[4] === '--create-baselines');
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}

module.exports = {
  addDependencyProof, assertComparableContracts, assertFullyEvaluated,
  canonicalizeDependencyProof, parseExactJson, prepareSnapshotTemplates, runSnapshotCases
};
