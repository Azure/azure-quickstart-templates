const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { assertEquivalentTemplates, normalizeParameterDefault } = require('./compare-arm-templates.cjs');
const { createBicepRpcClient } = require('./bicep-rpc-client.cjs');
const {
  canonicalizeParameterDefaultExpression,
  canonicalizeRuntimeExpression,
  collectEscapedLiterals
} = require('./arm-expression-utils.cjs');

const DEPENDENCIES_OUTPUT = '__migrationDependencies';
const DEPLOYMENTS_OUTPUT = '__migrationDeployments';
const MIGRATION_VAR_PREFIX = '__migrationDeps_';

function parseExactJson(text) {
  return JSON.parse(text, (_key, value, context) => {
    if (typeof value === 'number' && JSON.stringify(value) !== context?.source) {
      throw new Error('Snapshot proof requires lossless JSON numbers.');
    }
    return value;
  });
}

function isResourceObject(resources) {
  return resources !== null && typeof resources === 'object' && !Array.isArray(resources);
}

function resourceEntries(resources) {
  if (Array.isArray(resources)) return resources.map(resource => [null, resource]);
  if (isResourceObject(resources)) return Object.entries(resources);
  return [];
}

function collectDeclaredCopyNames(resources, found = new Set()) {
  for (const [symbolName, resource] of resourceEntries(resources)) {
    if (typeof resource?.copy?.name === 'string') found.add(resource.copy.name);
    if (symbolName && 'copy' in (resource ?? {})) found.add(symbolName);
    collectDeclaredCopyNames(resource?.resources, found);
  }
  return found;
}

function qualifyCopyIndex(value, copyName) {
  if (typeof value !== 'string' || !value.startsWith('[') || value.startsWith('[[')) return value;
  const escaped = copyName.replaceAll("'", "''");
  return value.replace(/\bcopyIndex\(\s*(\)|(?![\s']*'))/gi, (match, tail) =>
    tail === ')' ? `copyIndex('${escaped}')` : `copyIndex('${escaped}', `
  );
}

function addDependencyProof(template) {
  const symbolic = isResourceObject(template.resources);
  assert.ok(Array.isArray(template.resources) || (symbolic && template.languageVersion === '2.0'),
    'Snapshot proof requires an ARM resource array or a languageVersion 2.0 symbolic resources object.');
  assert.ok(!template.outputs?.[DEPENDENCIES_OUTPUT], 'Reserved migration output already exists.');
  assert.ok(!template.outputs?.[DEPLOYMENTS_OUTPUT], 'Reserved migration output already exists.');
  for (const name of Object.keys(template.variables ?? {})) {
    assert.ok(!name.startsWith(MIGRATION_VAR_PREFIX), `Reserved migration variable already exists: ${name}`);
  }
  const expression = value => {
    if (typeof value === 'boolean') return value ? 'true' : 'false';
    if (typeof value === 'string') {
      return value.startsWith('[') && !value.startsWith('[[')
        ? value.slice(1, -1) : `'${value.replaceAll("'", "''")}'`;
    }
    throw new Error(`Unsupported ARM expression value type: ${typeof value}`);
  };
  const combineConditions = (parentCondition, ownCondition) => {
    if (ownCondition === undefined) return parentCondition;
    if (parentCondition === true) return ownCondition;
    return `[and(${expression(parentCondition)}, ${expression(ownCondition)})]`;
  };
  const buildEntry = (type, name, condition, scope, copyName, symbolName, rawDependsOn) => ({
    type,
    name,
    condition,
    scope: scope ?? null,
    copyName: copyName ?? null,
    symbolName: symbolName ?? null,
    dependsOn: condition === true
      ? rawDependsOn
      : `[if(${expression(condition)}, createArray(${rawDependsOn.map(expression).join(', ')}), createArray())]`
  });

  const staticDependencies = [];
  const staticDeployments = [];
  const copyVariables = {};
  const copyExpressions = [];
  let copyCounter = 0;

  function visit(resource, parent, symbolName = null) {
    if (resource.existing === true) return;
    if (resource.type.toLowerCase() === 'microsoft.resources/deployments') {
      assert.ok(!parent, 'Snapshot proof does not support deployments nested inside other resources.');
      assert.ok(!('copy' in resource), 'Snapshot proof does not support copy loops on nested deployments.');
      assert.ok(resource.properties?.template && typeof resource.properties.template === 'object' &&
        !resource.properties?.templateLink,
        'Snapshot proof only supports inline nested deployments (not linked templateLink deployments).');
      const condition = combineConditions(true, resource.condition);
      const rawDependsOn = resource.dependsOn ?? [];
      staticDeployments.push({
        type: 'Microsoft.Resources/deployments',
        name: resource.name,
        symbolName: symbolName ?? null,
        condition,
        resourceGroup: resource.resourceGroup ?? null,
        subscriptionId: resource.subscriptionId ?? null,
        dependsOn: condition === true
          ? rawDependsOn
          : `[if(${expression(condition)}, createArray(${rawDependsOn.map(expression).join(', ')}), createArray())]`
      });
      return;
    }
    const alreadyQualified = Boolean(parent) &&
      resource.type.toLowerCase().startsWith(`${parent.type.toLowerCase()}/`);
    const type = parent && !alreadyQualified ? `${parent.type}/${resource.type}` : resource.type;
    const name = parent && !alreadyQualified
      ? `[concat(${expression(parent.name)}, '/', ${expression(resource.name)})]`
      : resource.name;
    const condition = combineConditions(parent?.condition ?? true, resource.condition);
    const scope = resource.scope ?? parent?.scope ?? null;
    const rawDependsOn = resource.dependsOn ?? [];

    if ('copy' in resource) {
      assert.ok(!parent?.copy, 'Snapshot proof does not support nested resource copy loops.');
      assert.ok(typeof resource.copy?.name === 'string' && resource.copy.name.length > 0,
        'Resource copy must declare a non-empty name.');
      assert.ok(resource.copy.count !== undefined, 'Resource copy must declare a count.');
      const copyName = resource.copy.name;
      const varName = `${MIGRATION_VAR_PREFIX}${copyCounter++}`;
      const q = v => qualifyCopyIndex(v, copyName);
      copyVariables[varName] = {
        copy: [{
          name: copyName,
          count: resource.copy.count,
          input: buildEntry(type, q(name), q(condition), q(scope), copyName, symbolName, rawDependsOn.map(q))
        }]
      };
      copyExpressions.push(`variables('${varName}')['${copyName.replaceAll("'", "''")}']`);
      for (const [, child] of resourceEntries(resource.resources)) {
        assert.ok(!('copy' in child), 'Snapshot proof does not support nested resource copy loops.');
        const childType = `${type}/${child.type}`;
        const childName = `[concat(${expression(name)}, '/', ${expression(child.name)})]`;
        const childCond = combineConditions(condition, child.condition);
        const childScope = child.scope ?? scope ?? null;
        const childVar = `${MIGRATION_VAR_PREFIX}${copyCounter++}`;
        copyVariables[childVar] = {
          copy: [{
            name: copyName,
            count: resource.copy.count,
            input: buildEntry(childType, q(childName), q(childCond), q(childScope), copyName, null, (child.dependsOn ?? []).map(q))
          }]
        };
        copyExpressions.push(`variables('${childVar}')['${copyName.replaceAll("'", "''")}']`);
      }
      return;
    }

    staticDependencies.push(buildEntry(type, name, condition, scope, null, symbolName, rawDependsOn));
    for (const [childSym, child] of resourceEntries(resource.resources)) {
      visit(child, { type, name, condition, scope, copy: null }, childSym);
    }
  }

  for (const [sym, resource] of resourceEntries(template.resources)) visit(resource, null, sym);

  const extraOutputs = staticDeployments.length > 0
    ? { [DEPLOYMENTS_OUTPUT]: { type: 'array', value: staticDeployments } }
    : {};

  if (copyExpressions.length === 0) {
    return {
      ...template,
      outputs: {
        ...template.outputs,
        [DEPENDENCIES_OUTPUT]: { type: 'array', value: staticDependencies },
        ...extraOutputs
      }
    };
  }

  const variables = { ...template.variables, ...copyVariables };
  const concatParts = [];
  if (staticDependencies.length > 0) {
    const staticVar = `${MIGRATION_VAR_PREFIX}static`;
    variables[staticVar] = staticDependencies;
    concatParts.push(`variables('${staticVar}')`);
  }
  concatParts.push(...copyExpressions);
  const value = concatParts.length === 1
    ? `[${concatParts[0]}]`
    : `[concat(${concatParts.join(', ')})]`;

  return {
    ...template,
    variables,
    outputs: {
      ...template.outputs,
      [DEPENDENCIES_OUTPUT]: { type: 'array', value },
      ...extraOutputs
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

function normalizeSnapshotValueDeep(value, escapedLiterals = new Set()) {
  if (typeof value === 'string') {
    if (/^\[.*\]$/s.test(value)) {
      return canonicalizeRuntimeExpression(value, normalizeArmResourceIdTypes, escapedLiterals);
    }
    return normalizeArmResourceIdTypes(value);
  }
  if (Array.isArray(value)) {
    return value.map(item => normalizeSnapshotValueDeep(item, escapedLiterals));
  }
  if (value && typeof value === 'object') {
    return Object.fromEntries(
      Object.entries(value).map(([key, child]) => [key, normalizeSnapshotValueDeep(child, escapedLiterals)])
    );
  }
  return value;
}

const RESOURCE_GROUP_SCHEMAS = [
  'https://schema.management.azure.com/schemas/2015-01-01/deploymentTemplate.json#',
  'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#'
];
const SUBSCRIPTION_SCHEMAS = [
  'https://schema.management.azure.com/schemas/2018-05-01/subscriptionDeploymentTemplate.json#'
];

function isSubscriptionTemplate(template) {
  return SUBSCRIPTION_SCHEMAS.includes(template.$schema);
}

function assertComparableContracts(original, compiled) {
  const supportedFields = new Set([
    '$schema', 'languageVersion', 'contentVersion', 'metadata', 'parameters', 'functions', 'variables', 'resources', 'outputs'
  ]);
  for (const template of [original, compiled]) {
    assert.ok(RESOURCE_GROUP_SCHEMAS.includes(template.$schema) || SUBSCRIPTION_SCHEMAS.includes(template.$schema),
      'Unsupported deployment scope/schema.');
    assert.ok(template.languageVersion === undefined || template.languageVersion === '2.0',
      `Unsupported languageVersion: ${template.languageVersion}`);
    for (const key of Object.keys(template)) {
      assert.ok(supportedFields.has(key), `Unsupported top-level template field: ${key}`);
    }
  }
  assert.equal(isSubscriptionTemplate(original), isSubscriptionTemplate(compiled),
    'Original and compiled deployment scopes differ.');
  assertEquivalentTemplates(JSON.stringify(original.metadata ? { metadata: original.metadata } : {}),
    JSON.stringify(compiled.metadata ? { metadata: compiled.metadata } : {}));
  const normalizeParameters = (parameters = {}) => Object.fromEntries(
    Object.entries(parameters).map(([name, parameter]) => {
      const normalized = normalizeParameterDefault(parameter);
      const withType = typeof normalized?.type === 'string'
        ? { ...normalized, type: normalized.type.toLowerCase() }
        : normalized;
      return [
        name,
        withType && Object.hasOwn(withType, 'defaultValue')
          ? { ...withType, defaultValue: canonicalizeParameterDefaultExpression(withType.defaultValue) }
          : withType
      ];
    })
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

function assertFullyEvaluated(snapshot, options = {}) {
  assert.deepStrictEqual(snapshot.diagnostics, [], 'Snapshot evaluation produced diagnostics.');
  const escapedLiterals = options.escapedLiterals ?? new Set();
  function visit(value) {
    if (typeof value === 'string') {
      if (/^\[.*\]$/s.test(value)) {
        canonicalizeRuntimeExpression(value, normalizeArmResourceIdTypes, escapedLiterals);
      }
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
      const { defaultValue, ...parameter } = normalizeParameterDefault(parameters[name]);
      parameters[name] = { ...parameter, type: parameter.type.toLowerCase().replace('secure', '') };
    }
    return { ...template, parameters };
  });
}

function normalizeScopeValue(scope, context) {
  if (scope === null || scope === undefined) return null;
  const normalized = normalizeArmResourceIdTypes(scope);
  if (/^\/subscriptions\//i.test(normalized) || /^\/providers\//i.test(normalized)) {
    return normalized;
  }
  if (context?.subscriptionId && context?.resourceGroup) {
    return normalizeArmResourceIdTypes(
      `/subscriptions/${context.subscriptionId}/resourceGroups/${context.resourceGroup}/providers/${scope}`
    );
  }
  return normalized;
}

function resolveDependencyTarget(entry, resources, declaredCopyNames = new Set()) {
  const normalizedFull = normalizeArmResourceIdTypes(entry);
  if (/^\/subscriptions\//i.test(normalizedFull) || /^\/providers\//i.test(normalizedFull)) {
    return [normalizedFull];
  }

  const relativeProbe = normalizeArmResourceIdTypes(`/providers/${entry}`);
  const normalizedRelative = relativeProbe.startsWith('/providers/')
    ? relativeProbe.slice('/providers/'.length)
    : null;

  if (declaredCopyNames.has(entry)) {
    return [...new Set(resources
      .filter(resource => resource.copyName === entry || resource.symbolName === entry)
      .map(resource => resource.id))];
  }

  const tiers = [
    resource => resource.symbolName !== null && resource.symbolName === entry,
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
    if (found.length === 1) return [found[0]];
    if (found.length > 1) {
      throw new Error(`Ambiguous dependsOn shorthand "${entry}" matches multiple resources: ${found.join(', ')}`);
    }
  }

  throw new Error(`Unresolved dependsOn shorthand "${entry}" does not match any resource in the template.`);
}

function activeDependenciesFromSnapshot(snapshot) {
  const dependencies = snapshot.outputs?.[DEPENDENCIES_OUTPUT];
  assert.ok(Array.isArray(dependencies), 'Snapshot has no dependency proof output array.');
  return dependencies.filter(entry => {
    if (entry.condition === undefined) return true;
    assert.equal(typeof entry.condition, 'boolean',
      `Resource condition for ${entry.type}/${entry.name} did not evaluate to a boolean.`);
    return entry.condition;
  });
}

function activeDeploymentsFromSnapshot(snapshot) {
  const deployments = snapshot.outputs?.[DEPLOYMENTS_OUTPUT];
  if (deployments === undefined) return [];
  assert.ok(Array.isArray(deployments), 'Snapshot has no nested deployment proof output array.');
  return deployments.filter(entry => {
    if (entry.condition === undefined) return true;
    assert.equal(typeof entry.condition, 'boolean',
      `Deployment condition for ${entry.name} did not evaluate to a boolean.`);
    return entry.condition;
  });
}

function canonicalizeDependencyProof(snapshot, context = null, options = {}) {
  const escapedLiterals = options.escapedLiterals ?? new Set();
  const declaredCopyNames = options.declaredCopyNames ?? new Set();
  const result = normalizeSnapshotValueDeep(structuredClone(snapshot), escapedLiterals);
  const activeDeps = activeDependenciesFromSnapshot(result);
  const activeDeployments = activeDeploymentsFromSnapshot(result);
  const sub = context?.subscriptionId ?? '00000000-0000-0000-0000-000000000000';
  const rg = context?.resourceGroup ?? null;
  const copyNameByKey = new Map();
  const symbolNameByKey = new Map();
  for (const dep of activeDeps) {
    const key = `${dep.type.toLowerCase()}|${dep.name}`;
    if (dep.copyName) copyNameByKey.set(key, dep.copyName);
    if (dep.symbolName) symbolNameByKey.set(key, dep.symbolName);
  }
  const declaredResources = [
    ...result.predictedResources.map(resource => {
      const lowerType = resource.type.toLowerCase();
      resource.type = lowerType;
      const providersIndex = resource.id.indexOf('/providers/');
      const key = `${lowerType}|${resource.name}`;
      return {
        id: resource.id,
        lowerType,
        name: resource.name,
        leafName: resource.name.split('/').at(-1),
        relativeId: providersIndex >= 0 ? resource.id.slice(providersIndex + '/providers/'.length) : null,
        copyName: copyNameByKey.get(key) ?? null,
        symbolName: symbolNameByKey.get(key) ?? null
      };
    }),
    ...(result.outputs?.[DEPLOYMENTS_OUTPUT] ?? []).map(dep => {
      const targetSub = dep.subscriptionId || sub;
      const targetRg = dep.resourceGroup || rg;
      const lowerType = 'microsoft.resources/deployments';
      const id = targetRg
        ? `/subscriptions/${targetSub}/resourceGroups/${targetRg}/providers/${lowerType}/${dep.name}`
        : `/subscriptions/${targetSub}/providers/${lowerType}/${dep.name}`;
      return {
        id,
        lowerType,
        name: dep.name,
        leafName: dep.name,
        relativeId: `${lowerType}/${dep.name}`,
        copyName: null,
        symbolName: dep.symbolName ?? null
      };
    })
  ];
  if (activeDeployments.length > 0) {
    result.predictedResources.sort((a, b) => a.id.localeCompare(b.id));
  }
  const predictedKeys = new Set(declaredResources.map(r => `${r.lowerType}|${r.name}`));
  for (const dep of result.outputs?.[DEPENDENCIES_OUTPUT] ?? []) {
    if (dep.condition !== false) continue;
    const lowerType = dep.type.toLowerCase();
    const key = `${lowerType}|${dep.name}`;
    if (predictedKeys.has(key)) continue;
    const typeParts = lowerType.split('/');
    const nameParts = dep.name.split('/');
    let resourcePath;
    const providersIdx = typeParts.indexOf('providers');
    if (providersIdx > 0 && nameParts.length === providersIdx + 1) {
      const parentPath = `${typeParts[0]}/${typeParts.slice(1, providersIdx).map((t, i) => `${t}/${nameParts[i]}`).join('/')}`;
      const extPath = `providers/${nameParts[providersIdx - 1].toLowerCase()}/${typeParts.slice(providersIdx + 1).join('/')}/${nameParts.slice(providersIdx).join('/')}`;
      resourcePath = `${parentPath}/${extPath}`;
    } else if (providersIdx > 0 && nameParts.length >= 3) {
      resourcePath = `${typeParts[0]}/${typeParts[1]}/${nameParts[0]}/providers/${nameParts[1].toLowerCase()}/${typeParts.slice(providersIdx + 1).join('/')}/${nameParts.slice(2).join('/')}`;
    } else {
      resourcePath = `${lowerType}/${dep.name}`;
    }
    const id = `/subscriptions/${sub}/resourceGroups/${rg ?? 'rg'}/providers/${resourcePath}`;
    declaredResources.push({
      id,
      lowerType,
      name: dep.name,
      leafName: dep.name.split('/').at(-1),
      relativeId: resourcePath,
      copyName: dep.copyName ?? null
    });
  }
  // Only the synthetic graph resolves ARM dependsOn shorthands, normalizes
  // resource scopes, and treats edge order as irrelevant. Resource data and
  // user outputs still require exact array order.
  result.outputs[DEPENDENCIES_OUTPUT] = activeDeps.map(resource => {
    const { copyName, symbolName, condition, scope, ...rest } = resource;
    const normalized = {
      ...rest,
      type: resource.type.toLowerCase(),
      dependsOn: resource.dependsOn
        .flatMap(entry => resolveDependencyTarget(entry, declaredResources, declaredCopyNames))
        .sort()
    };
    if (scope !== undefined && scope !== null) {
      normalized.scope = normalizeScopeValue(scope, context);
    }
    return normalized;
  }).sort((a, b) => a.type.localeCompare(b.type) || a.name.localeCompare(b.name));
  if (result.outputs?.[DEPLOYMENTS_OUTPUT] !== undefined) {
    result.outputs[DEPLOYMENTS_OUTPUT] = activeDeployments.map(dep => ({
      name: dep.name,
      resourceGroup: dep.resourceGroup ?? rg,
      subscriptionId: dep.subscriptionId ?? sub,
      dependsOn: dep.dependsOn
        .flatMap(entry => resolveDependencyTarget(entry, declaredResources, declaredCopyNames))
        .sort()
    })).sort((a, b) => a.name.localeCompare(b.name));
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
  const escapedLiterals = new Set([
    ...collectEscapedLiterals(original),
    ...collectEscapedLiterals(compiled)
  ]);
  const copyNamesByLabel = {
    original: collectDeclaredCopyNames(original.resources),
    compiled: collectDeclaredCopyNames(compiled.resources)
  };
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
      const subscriptionScope = isSubscriptionTemplate(original);
      assert.ok(context.tenantId && context.subscriptionId &&
        (subscriptionScope || context.resourceGroup) &&
        context.location && context.deploymentName, 'Explicit simulated context is required.');
      const metadata = {
        tenantId: context.tenantId,
        subscriptionId: context.subscriptionId,
        ...(subscriptionScope ? {} : { resourceGroup: context.resourceGroup }),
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
        assertFullyEvaluated(snapshot, { escapedLiterals });
        assert.ok(Array.isArray(snapshot.predictedResources), 'Snapshot has no predicted resource list.');
        const activeDeps = activeDependenciesFromSnapshot(snapshot);
        const activeDeployments = activeDeploymentsFromSnapshot(snapshot);
        if (activeDeployments.length === 0) {
          assert.equal(snapshot.predictedResources.length, activeDeps.length,
            'Snapshot omitted resources; partial prediction cannot prove equivalence.');
        } else {
          assert.ok(snapshot.predictedResources.length >= activeDeps.length,
            'Snapshot omitted root resources when expanding nested deployments.');
        }
        evaluated[label] = snapshot;
      }
      assertEquivalentTemplates(
        JSON.stringify(canonicalizeDependencyProof(evaluated.original, context, {
          escapedLiterals,
          declaredCopyNames: copyNamesByLabel.original
        })),
        JSON.stringify(canonicalizeDependencyProof(evaluated.compiled, context, {
          escapedLiterals,
          declaredCopyNames: copyNamesByLabel.compiled
        }))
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
