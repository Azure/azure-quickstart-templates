const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const test = require('node:test');
const {
  addDependencyProof, assertComparableContracts, assertFullyEvaluated,
  canonicalizeDependencyProof, parseExactJson, runSnapshotCases
} = require('../../.github/scripts/snapshot-arm-equivalence.cjs');

test('exposes dependency edges that resource snapshots omit without changing original outputs', () => {
  const template = {
    resources: [{
      type: 'Microsoft.Network/virtualNetworks',
      name: "[parameters('name')]",
      dependsOn: ["[resourceId('Microsoft.Network/networkSecurityGroups', 'nsg')]"]
    }],
    outputs: { name: { type: 'string', value: "[parameters('name')]" } }
  };
  const proof = addDependencyProof(template);
  assert.deepStrictEqual(proof.outputs.name, template.outputs.name);
  assert.deepStrictEqual(proof.outputs.__migrationDependencies.value, [{
    type: 'Microsoft.Network/virtualNetworks',
    name: "[parameters('name')]",
    dependsOn: ["[resourceId('Microsoft.Network/networkSecurityGroups', 'nsg')]"]
  }]);
  assert.equal(template.outputs.__migrationDependencies, undefined);
  const removed = addDependencyProof({
    ...template, resources: [{ ...template.resources[0], dependsOn: [] }]
  });
  assert.notDeepStrictEqual(removed.outputs.__migrationDependencies,
    proof.outputs.__migrationDependencies);
});

test('blocks unsupported resource shapes instead of producing partial proof', () => {
  const resource = { type: 'Microsoft.Network/virtualNetworks', name: 'vnet' };
  for (const field of ['copy', 'condition', 'scope']) {
    assert.throws(() => addDependencyProof({ resources: [{ ...resource, [field]: {} }] }),
      /does not support/);
  }
  assert.throws(() => addDependencyProof({
    resources: [{ type: 'Microsoft.Resources/deployments', name: 'module' }]
  }), /nested deployments/);
});

test('preserves nested resource identity and explicit dependencies in the proof output', () => {
  const proof = addDependencyProof({ resources: [{
    type: 'Microsoft.ServiceBus/namespaces',
    name: "[parameters('namespaceName')]",
    resources: [{
      type: 'topics', name: 'topic',
      dependsOn: ["[resourceId('Microsoft.ServiceBus/namespaces', parameters('namespaceName'))]"]
    }]
  }] });
  assert.deepStrictEqual(proof.outputs.__migrationDependencies.value, [
    { type: 'Microsoft.ServiceBus/namespaces', name: "[parameters('namespaceName')]", dependsOn: [] },
    {
      type: 'Microsoft.ServiceBus/namespaces/topics',
      name: "[concat(parameters('namespaceName'), '/', 'topic')]",
      dependsOn: ["[resourceId('Microsoft.ServiceBus/namespaces', parameters('namespaceName'))]"]
    }
  ]);
});
test('compares parameter constraints, output contracts, functions, and content version', () => {
  const original = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    contentVersion: '1.0.0.0',
    parameters: { name: { type: 'string', minLength: 3 } },
    outputs: { id: { type: 'string', value: 'original' } }
  };
  assertComparableContracts(original, {
    ...original, outputs: { id: { type: 'string', value: 'refactored' } }
  });
  for (const compiled of [
    { ...original, parameters: { name: { type: 'string', minLength: 1 } } },
    { ...original, parameters: { name: { type: 'secureString', minLength: 3 } } },
    { ...original, outputs: {} },
    { ...original, functions: [{ namespace: 'changed' }] },
    { ...original, contentVersion: '2.0.0.0' }
  ]) {
    assert.throws(() => assertComparableContracts(original, compiled));
  }
});

test('rejects unsupported deployment scopes, fields, and changed user metadata', () => {
  const original = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    contentVersion: '1.0.0.0'
  };
  for (const compiled of [
    { ...original, $schema: 'https://schema.management.azure.com/schemas/2018-05-01/subscriptionDeploymentTemplate.json#' },
    { ...original, definitions: {} },
    { ...original, metadata: { description: 'changed' } }
  ]) {
    assert.throws(() => assertComparableContracts(original, compiled));
  }
});
test('rejects diagnostics and unresolved expressions anywhere in a snapshot', () => {
  assertFullyEvaluated({ diagnostics: [], predictedResources: [], outputs: { name: 'evaluated' } });
  assert.throws(() => assertFullyEvaluated({ diagnostics: [{ message: 'Not evaluated' }] }));
  assert.throws(() => assertFullyEvaluated({
    diagnostics: [], outputs: { nested: [{ value: "[reference('unresolved')]" }] }
  }), /unresolved/);
});

test('rejects lossy JSON parsing before constructing a proof template', () => {
  assert.equal(parseExactJson('{"value":100}').value, 100);
  assert.throws(() => parseExactJson('{"value":9007199254740993}'), /lossless/);
  assert.throws(() => parseExactJson('{"value":0.12345678901234567891}'), /lossless/);
});

test('canonicalizes only synthetic dependency edge order, not resource arrays or user outputs', () => {
  const snapshot = {
    predictedResources: [{ properties: { values: ['b', 'a'] } }],
    outputs: {
      userValues: ['b', 'a'],
      __migrationDependencies: [{ type: 'type', name: 'name', dependsOn: ['b', 'a'] }]
    }
  };
  const canonical = canonicalizeDependencyProof(snapshot);
  assert.deepStrictEqual(canonical.outputs.__migrationDependencies[0].dependsOn, ['a', 'b']);
  assert.deepStrictEqual(canonical.predictedResources, snapshot.predictedResources);
  assert.deepStrictEqual(canonical.outputs.userValues, ['b', 'a']);
  assert.deepStrictEqual(snapshot.outputs.__migrationDependencies[0].dependsOn, ['b', 'a']);
});

test('real snapshots reject property, output, and dependency mutations without updating baselines',
  { skip: !process.env.BICEP }, t => {
    const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'snapshot-mutations-'));
    t.after(() => fs.rmSync(directory, { recursive: true, force: true }));
    const original = {
      $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
      contentVersion: '1.0.0.0',
      parameters: { name: { type: 'string', defaultValue: 'snapshotalpha' } },
      resources: [
        {
          type: 'Microsoft.Storage/storageAccounts', apiVersion: '2023-01-01',
          name: "[parameters('name')]", location: "[resourceGroup().location]",
          sku: { name: 'Standard_LRS' }, kind: 'StorageV2', properties: {}
        },
        {
          type: 'Microsoft.Storage/storageAccounts', apiVersion: '2023-01-01',
          name: 'snapshotdependent', location: "[resourceGroup().location]",
          sku: { name: 'Standard_LRS' }, kind: 'StorageV2', properties: {},
          dependsOn: ["[resourceId('Microsoft.Storage/storageAccounts', parameters('name'))]"]
        }
      ],
      outputs: { name: { type: 'string', value: "[parameters('name')]" } }
    };
    const context = {
      tenantId: '11111111-1111-1111-1111-111111111111',
      subscriptionId: '22222222-2222-2222-2222-222222222222',
      resourceGroup: 'snapshot-rg', location: 'eastus', deploymentName: 'snapshot'
    };
    const cases = { cases: [
      { name: 'defaults', parameters: {}, context },
      { name: 'override', parameters: { name: 'snapshotbeta' }, context },
      { name: 'context', parameters: {}, context: { ...context, location: 'westus2' } }
    ] };
    const originalPath = path.join(directory, 'original.json');
    const compiledPath = path.join(directory, 'compiled.json');
    const casesPath = path.join(directory, 'cases.json');
    fs.writeFileSync(originalPath, JSON.stringify(original));
    fs.writeFileSync(compiledPath, JSON.stringify(original));
    fs.writeFileSync(casesPath, JSON.stringify(cases));
    runSnapshotCases(originalPath, compiledPath, casesPath, process.env.BICEP, true);
    const baselines = cases.cases.map(item => fs.readFileSync(
      path.join(directory, `${item.name}.snapshot.json`), 'utf8'));

    for (const mutate of [
      template => { template.resources[0].sku.name = 'Standard_GRS'; },
      template => { template.outputs.name.value = 'changed'; },
      template => { template.resources[1].dependsOn = []; }
    ]) {
      const changed = structuredClone(original);
      mutate(changed);
      fs.writeFileSync(compiledPath, JSON.stringify(changed));
      assert.throws(() => runSnapshotCases(
        originalPath, compiledPath, casesPath, process.env.BICEP), /Compiled Bicep differs/);
      cases.cases.forEach((item, index) => {
        assert.equal(fs.readFileSync(path.join(directory, `${item.name}.snapshot.json`), 'utf8'),
          baselines[index]);
      });
    }
    assert.throws(() => runSnapshotCases(
      originalPath, originalPath, casesPath, process.env.BICEP, true), /Refusing to overwrite/);
  });
