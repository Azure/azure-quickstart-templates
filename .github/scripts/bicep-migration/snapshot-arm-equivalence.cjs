const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { assertEquivalentTemplates } = require('./compare-arm-templates.cjs');
const { createBicepRpcClient } = require('./bicep-rpc-client.cjs');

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

function normalizeArmResourceIdTypes(value) {
  if (typeof value !== 'string' || !value.startsWith('/')) return value;
  const parts = value.split('/');
  let index = 1;
  if (parts[index]?.toLowerCase() === 'subscriptions' && index + 1 < parts.length) {
    parts[index] = 'subscriptions';
    index += 2;
  }
  if (parts[index]?.toLowerCase() === 'resourcegroups' && index + 1 < parts.length) {
    parts[index] = 'resourceGroups';
    index += 2;
  }
  if (parts[index]?.toLowerCase() !== 'providers') return value;
  let hasResource = false;
  while (index < parts.length) {
    if (parts[index].toLowerCase() === 'providers') {
      parts[index] = 'providers';
      if (index + 3 >= parts.length) return value;
      parts[index + 1] = parts[index + 1].toLowerCase();
      parts[index + 2] = parts[index + 2].toLowerCase();
      index += 4;
      hasResource = true;
    } else {
      if (index + 1 >= parts.length) return value;
      parts[index] = parts[index].toLowerCase();
      index += 2;
    }
  }
  return hasResource ? parts.join('/') : value;
}

function normalizeResourceIdTypesDeep(value) {
  if (typeof value === 'string') return normalizeArmResourceIdTypes(value);
  if (Array.isArray(value)) return value.map(normalizeResourceIdTypesDeep);
  if (value && typeof value === 'object') {
    return Object.fromEntries(
      Object.entries(value).map(([key, child]) => [key, normalizeResourceIdTypesDeep(child)])
    );
  }
  return value;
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
  const normalizeParameters = (parameters = {}) => Object.fromEntries(
    Object.entries(parameters).map(([name, parameter]) => [
      name,
      typeof parameter?.type === 'string'
        ? { ...parameter, type: parameter.type.toLowerCase() }
        : parameter
    ])
  );
  assert.deepStrictEqual(normalizeParameters(compiled.parameters), normalizeParameters(original.parameters),
    'Parameter contracts differ.');
  assert.deepStrictEqual(compiled.functions ?? [], original.functions ?? [],
    'Template functions differ.');
  assert.match(original.contentVersion ?? '', /^\d+\.\d+\.\d+\.\d+$/,
    'Original contentVersion must be a valid 4-part version string.');
  assert.equal(compiled.contentVersion, '1.0.0.0', 'Compiled contentVersion must be 1.0.0.0.');
  const outputContracts = template => Object.fromEntries(
    Object.entries(template.outputs ?? {}).map(([name, output]) => {
      const { value, ...contract } = output;
      return [
        name,
        typeof contract.type === 'string'
          ? { ...contract, type: contract.type.toLowerCase() }
          : contract
      ];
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

function resolveDependencyTarget(entry, resources) {
  const normalizedFull = normalizeArmResourceIdTypes(entry);
  if (/^\/subscriptions\//i.test(normalizedFull) || /^\/providers\//i.test(normalizedFull)) {
    return normalizedFull;
  }

  const relativeProbe = normalizeArmResourceIdTypes(`/providers/${entry}`);
  const normalizedRelative = relativeProbe.startsWith('/providers/')
    ? relativeProbe.slice('/providers/'.length)
    : null;

  const tiers = [
    resource => normalizedRelative !== null && resource.relativeId === normalizedRelative,
    resource => {
      const prefix = `${resource.lowerType}/`;
      return entry.length > prefix.length &&
        entry.slice(0, prefix.length).toLowerCase() === prefix &&
        entry.slice(prefix.length) === resource.name;
    },
    resource => resource.name === entry,
    resource => resource.leafName === entry
  ];

  for (const matches of tiers) {
    const found = [...new Set(resources.filter(matches).map(resource => resource.id))];
    if (found.length === 1) return found[0];
    if (found.length > 1) {
      throw new Error(`Ambiguous dependsOn shorthand "${entry}" matches multiple resources: ${found.join(', ')}`);
    }
  }

  throw new Error(`Unresolved dependsOn shorthand "${entry}" does not match any resource in the template.`);
}

function canonicalizeDependencyProof(snapshot) {
  const result = normalizeResourceIdTypesDeep(structuredClone(snapshot));
  const declaredResources = result.predictedResources.map(resource => {
    const lowerType = resource.type.toLowerCase();
    resource.type = lowerType;
    const providersIndex = resource.id.indexOf('/providers/');
    return {
      id: resource.id,
      lowerType,
      name: resource.name,
      leafName: resource.name.split('/').at(-1),
      relativeId: providersIndex >= 0 ? resource.id.slice(providersIndex + '/providers/'.length) : null
    };
  });
  // Only the synthetic graph resolves ARM dependsOn shorthands and treats edge
  // order as irrelevant. Resource data and user outputs still require exact array order.
  for (const resource of result.outputs[DEPENDENCIES_OUTPUT]) {
    resource.type = resource.type.toLowerCase();
    resource.dependsOn = resource.dependsOn
      .map(entry => resolveDependencyTarget(entry, declaredResources))
      .sort();
  }
  return result;
}

async function runSnapshotCases(originalPath, compiledPath, casesPath, bicep, existingClient) {
  const original = parseExactJson(fs.readFileSync(originalPath, 'utf8'));
  const compiled = parseExactJson(fs.readFileSync(compiledPath, 'utf8'));
  const { cases, syntheticSecureParameters } = parseExactJson(fs.readFileSync(casesPath, 'utf8'));
  assert.ok(cases.length >= 3, 'At least three simulated cases are required.');
  assert.equal(new Set(cases.map(item => item.name)).size, cases.length, 'Case names must be unique.');
  const [originalSnapshot, compiledSnapshot] = prepareSnapshotTemplates(
    original, compiled, cases, syntheticSecureParameters);
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'arm-snapshots-'));
  const client = existingClient || createBicepRpcClient(bicep);
  try {
    for (const [label, template] of [['original', originalSnapshot], ['compiled', compiledSnapshot]]) {
      fs.writeFileSync(path.join(directory, `${label}.json`), JSON.stringify(addDependencyProof(template)));
    }
    for (const scenario of cases) {
      assert.match(scenario.name, /^[a-z0-9-]+$/, 'Unsafe snapshot case name.');
      const parameters = Object.entries(scenario.parameters)
        .map(([name, value]) => `param ${name} = ${toBicepValue(value)}`).join('\n');
      const context = scenario.context;
      assert.ok(context.tenantId && context.subscriptionId && context.resourceGroup &&
        context.location && context.deploymentName, 'Explicit simulated context is required.');
      const metadata = {
        tenantId: context.tenantId,
        subscriptionId: context.subscriptionId,
        resourceGroup: context.resourceGroup,
        location: context.location,
        deploymentName: context.deploymentName
      };
      const evaluated = {};
      for (const label of ['original', 'compiled']) {
        const parametersPath = path.join(directory, `${scenario.name}.${label}.bicepparam`);
        fs.writeFileSync(parametersPath, `using './${label}.json'\n\n${parameters}\n`);
        let response;
        try {
          response = await client.request('bicep/getSnapshot', {
            path: parametersPath,
            metadata,
            externalInputs: []
          });
        } catch (error) {
          throw new Error(`${scenario.name} (${label}): snapshot failed.\n${error.message}`);
        }
        assert.ok(typeof response?.snapshot === 'string' && response.snapshot.length > 0,
          `${scenario.name} (${label}): snapshot returned no content.`);
        const snapshot = parseExactJson(response.snapshot);
        assertFullyEvaluated(snapshot);
        assert.ok(Array.isArray(snapshot.predictedResources), 'Snapshot has no predicted resource list.');
        assert.equal(snapshot.predictedResources.length, snapshot.outputs[DEPENDENCIES_OUTPUT].length,
          'Snapshot omitted resources; partial prediction cannot prove equivalence.');
        evaluated[label] = snapshot;
      }
      assertEquivalentTemplates(
        JSON.stringify(canonicalizeDependencyProof(evaluated.original)),
        JSON.stringify(canonicalizeDependencyProof(evaluated.compiled))
      );
    }
    console.log(`Snapshot equality passed for ${cases.length} simulated cases, including dependency outputs.`);
  } finally {
    if (!existingClient) client.close();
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
  (async () => {
    const args = process.argv.slice(2);
    assert.equal(args.length, 4,
      'Usage: node snapshot-arm-equivalence.cjs <original.json> <compiled.json> <cases.json> <bicep>');
    await runSnapshotCases(...args);
  })().catch(error => {
    console.error(error.message);
    process.exitCode = 1;
  });
}

module.exports = {
  addDependencyProof, assertComparableContracts, assertFullyEvaluated,
  canonicalizeDependencyProof, normalizeArmResourceIdTypes, parseExactJson,
  prepareSnapshotTemplates, runSnapshotCases
};
