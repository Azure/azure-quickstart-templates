const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { test } = require('node:test');

const {
  assertComparableContracts,
  canonicalizeDependencyProof,
  normalizeArmResourceIdTypes,
  prepareSnapshotTemplates,
  runSnapshotCases
} = require('../snapshot-arm-equivalence.cjs');
const { assertEquivalentTemplates } = require('../compare-arm-templates.cjs');

const bicep = process.env.BICEP_CLI || 'bicep';
const ctx1 = {
  tenantId: '11111111-1111-1111-1111-111111111111',
  subscriptionId: '22222222-2222-2222-2222-222222222222',
  resourceGroup: 'rg-alpha',
  location: 'eastus',
  deploymentName: 'dep-alpha'
};
const ctx2 = {
  tenantId: '33333333-3333-3333-3333-333333333333',
  subscriptionId: '44444444-4444-4444-4444-444444444444',
  resourceGroup: 'rg-beta',
  location: 'westus2',
  deploymentName: 'dep-beta'
};

test('strict comparison accepts only parameter defaultvalue spelling differences', () => {
  const original = { parameters: { enabled: { type: 'bool', defaultvalue: true } } };
  const compiled = { parameters: { enabled: { type: 'bool', defaultValue: true } } };
  const compare = (a, b) => assertEquivalentTemplates(JSON.stringify(a), JSON.stringify(b));

  assert.doesNotThrow(() => compare(original, compiled));
  assert.doesNotThrow(() => compare(compiled, original));
  assert.throws(() => compare(original, { parameters: { enabled: { type: 'bool', defaultValue: false } } }));
  assert.throws(() => compare(original, { parameters: { enabled: { type: 'bool' } } }));
  assert.throws(() => compare(original, {
    parameters: { enabled: { type: 'bool', defaultvalue: true, defaultValue: true } }
  }), /both defaultvalue and defaultValue/);
  assert.throws(() => compare(
    { parameters: { enabled: { type: 'object', defaultValue: { defaultvalue: true } } } },
    { parameters: { enabled: { type: 'object', defaultValue: { defaultValue: true } } } }
  ));
  assert.throws(() => compare(
    { resources: [{ properties: { defaultvalue: true } }] },
    { resources: [{ properties: { defaultValue: true } }] }
  ));
  assert.throws(() => assertEquivalentTemplates(
    '{"parameters":{"number":{"type":"int","defaultvalue":1.0}}}',
    '{"parameters":{"number":{"type":"int","defaultValue":1}}}'
  ));
});

test('normalizeArmResourceIdTypes lowercases provider/type segments but preserves names and non-IDs', () => {
  assert.equal(
    normalizeArmResourceIdTypes('/subscriptions/Sub-1/resourceGroups/MyRG/providers/Microsoft.Relay/Namespaces/MyNamespace'),
    '/subscriptions/Sub-1/resourceGroups/MyRG/providers/microsoft.relay/namespaces/MyNamespace'
  );
  assert.equal(
    normalizeArmResourceIdTypes('/subscriptions/Sub-1/resourceGroups/MyRG/providers/Microsoft.ApiManagement/Service/MySvc/providers/Microsoft.Insights/DiagnosticSettings/Service'),
    '/subscriptions/Sub-1/resourceGroups/MyRG/providers/microsoft.apimanagement/service/MySvc/providers/microsoft.insights/diagnosticsettings/Service'
  );
  assert.equal(
    normalizeArmResourceIdTypes('/subscriptions/Sub-1/resourceGroups/MyRG/providers/Microsoft.DevTestLab/labs/LabA/virtualNetworks/DtlLabA'),
    '/subscriptions/Sub-1/resourceGroups/MyRG/providers/microsoft.devtestlab/labs/LabA/virtualnetworks/DtlLabA'
  );
  assert.equal(
    normalizeArmResourceIdTypes('https://example.invalid/providers/Microsoft.Test/a/b'),
    'https://example.invalid/providers/Microsoft.Test/a/b'
  );
  assert.equal(normalizeArmResourceIdTypes('/api/v1/Items'), '/api/v1/Items');
});

test('assertComparableContracts accepts parameter/output type casing and valid 4-part contentVersion', () => {
  const original = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    contentVersion: '1.0.0.1',
    parameters: {
      name: { type: 'String', defaultvalue: 'MyApp' },
      secret: { type: 'SecureString' },
      count: { type: 'Int', minValue: 1 }
    },
    outputs: { out: { type: 'String', value: 'ok' } },
    resources: []
  };
  const compiled = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    contentVersion: '1.0.0.0',
    parameters: {
      name: { type: 'string', defaultValue: 'MyApp' },
      secret: { type: 'securestring' },
      count: { type: 'int', minValue: 1 }
    },
    outputs: { out: { type: 'string', value: 'ok' } },
    resources: []
  };
  assert.doesNotThrow(() => assertComparableContracts(original, compiled));

  const wrongType = structuredClone(compiled);
  wrongType.parameters.secret.type = 'string';
  assert.throws(() => assertComparableContracts(original, wrongType), /Parameter contracts differ/);

  const wrongDefault = structuredClone(compiled);
  wrongDefault.parameters.name.defaultValue = 'Other';
  assert.throws(() => assertComparableContracts(original, wrongDefault), /Parameter contracts differ/);

  const ambiguous = structuredClone(original);
  ambiguous.parameters.name.defaultValue = 'MyApp';
  assert.throws(() => assertComparableContracts(ambiguous, compiled), /both defaultvalue and defaultValue/);

  const badVersion = structuredClone(original);
  badVersion.contentVersion = 'not-a-version';
  assert.throws(() => assertComparableContracts(badVersion, compiled), /Original contentVersion/);

  const badCompiledVersion = structuredClone(compiled);
  badCompiledVersion.contentVersion = '2.0.0.0';
  assert.throws(() => assertComparableContracts(original, badCompiledVersion), /Compiled contentVersion/);
});

test('canonicalizeDependencyProof resolves bare-name, type/name, relative-id, and child-leaf shorthands', () => {
  const mkSnapshot = (typeCasing, deps) => ({
    diagnostics: [],
    predictedResources: [
      {
        id: `/subscriptions/sub1/resourceGroups/rg1/providers/Microsoft.DataFactory/${typeCasing}/MyFactory`,
        type: `Microsoft.DataFactory/${typeCasing}`,
        name: 'MyFactory',
        apiVersion: '2018-06-01',
        properties: {}
      },
      {
        id: `/subscriptions/sub1/resourceGroups/rg1/providers/Microsoft.DataFactory/${typeCasing}/MyFactory/linkedservices/StorageLS`,
        type: `Microsoft.DataFactory/${typeCasing}/linkedservices`,
        name: 'MyFactory/StorageLS',
        apiVersion: '2018-06-01',
        properties: {}
      },
      {
        id: `/subscriptions/sub1/resourceGroups/rg1/providers/Microsoft.DataFactory/${typeCasing}/MyFactory/datasets/InputDS`,
        type: `Microsoft.DataFactory/${typeCasing}/datasets`,
        name: 'MyFactory/InputDS',
        apiVersion: '2018-06-01',
        properties: {
          refId: `/subscriptions/sub1/resourceGroups/rg1/providers/Microsoft.DataFactory/${typeCasing}/MyFactory/linkedservices/StorageLS`
        }
      }
    ],
    outputs: {
      __migrationDependencies: [
        { type: `Microsoft.DataFactory/${typeCasing}`, name: 'MyFactory', dependsOn: [] },
        { type: `Microsoft.DataFactory/${typeCasing}/linkedservices`, name: 'MyFactory/StorageLS', dependsOn: deps.ls },
        { type: `Microsoft.DataFactory/${typeCasing}/datasets`, name: 'MyFactory/InputDS', dependsOn: deps.ds }
      ]
    }
  });

  const original = mkSnapshot('Factories', {
    ls: ['MyFactory'],
    ds: ['StorageLS', 'Microsoft.DataFactory/Factories/MyFactory']
  });
  const compiled = mkSnapshot('factories', {
    ls: ['/subscriptions/sub1/resourceGroups/rg1/providers/Microsoft.DataFactory/factories/MyFactory'],
    ds: [
      '/subscriptions/sub1/resourceGroups/rg1/providers/Microsoft.DataFactory/factories/MyFactory',
      '/subscriptions/sub1/resourceGroups/rg1/providers/Microsoft.DataFactory/factories/MyFactory/linkedservices/StorageLS'
    ]
  });

  assertEquivalentTemplates(
    JSON.stringify(canonicalizeDependencyProof(original)),
    JSON.stringify(canonicalizeDependencyProof(compiled))
  );

  const unresolved = mkSnapshot('Factories', { ls: ['NonExistent'], ds: [] });
  assert.throws(() => canonicalizeDependencyProof(unresolved), /Unresolved dependsOn shorthand/);

  const ambiguous = structuredClone(original);
  ambiguous.predictedResources.push({
    id: '/subscriptions/sub1/resourceGroups/rg1/providers/Microsoft.DataFactory/Factories/Other/linkedservices/StorageLS',
    type: 'Microsoft.DataFactory/Factories/linkedservices',
    name: 'Other/StorageLS',
    apiVersion: '2018-06-01',
    properties: {}
  });
  assert.throws(() => canonicalizeDependencyProof(ambiguous), /Ambiguous dependsOn shorthand/);

  const wrongNameCase = structuredClone(compiled);
  wrongNameCase.predictedResources[0].id =
    '/subscriptions/sub1/resourceGroups/rg1/providers/Microsoft.DataFactory/factories/myfactory';
  assert.throws(() => assertEquivalentTemplates(
    JSON.stringify(canonicalizeDependencyProof(original)),
    JSON.stringify(canonicalizeDependencyProof(wrongNameCase))
  ), /differs from the original ARM template/);
});

test('prepareSnapshotTemplates enforces explicit synthetic secure parameters without mutating inputs', () => {
  const original = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    contentVersion: '1.0.0.0',
    parameters: {
      password: { type: 'SecureString', defaultvalue: 'unused' },
      name: { type: 'String', defaultValue: 'app' }
    },
    resources: []
  };
  const compiled = {
    ...original,
    parameters: {
      password: { type: 'securestring', defaultValue: 'unused' },
      name: { type: 'string', defaultValue: 'app' }
    }
  };
  const cases = ['a', 'b', 'c'].map(n => ({
    name: n,
    parameters: { password: 'PLACEHOLDER_SECURE_VALUE' },
    context: ctx1
  }));
  const [origEval, compEval] = prepareSnapshotTemplates(original, compiled, cases, ['password']);
  assert.equal(origEval.parameters.password.type, 'string');
  assert.equal(compEval.parameters.password.type, 'string');
  assert.equal('defaultValue' in origEval.parameters.password, false);
  assert.equal('defaultvalue' in origEval.parameters.password, false);
  assert.equal(original.parameters.password.type, 'SecureString');
  assert.throws(() => prepareSnapshotTemplates(original, compiled, cases, []), /syntheticSecureParameters/);
});

test('native snapshot: resource-type casing, bare-name dependsOn, parameter casing, and contentVersion', async t => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'tier1-native-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));

  const original = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    contentVersion: '1.0.0.1',
    parameters: {
      namespaceName: { type: 'String' },
      queueName: { type: 'String', defaultvalue: 'orders' },
      adminPassword: { type: 'SecureString' },
      location: { type: 'String', defaultValue: '[resourceGroup().location]' }
    },
    resources: [
      {
        type: 'Microsoft.ServiceBus/Namespaces',
        apiVersion: '2021-11-01',
        name: "[parameters('namespaceName')]",
        location: "[parameters('location')]",
        sku: { name: 'Standard', tier: 'Standard' },
        tags: { secret: "[parameters('adminPassword')]" },
        properties: {}
      },
      {
        type: 'Microsoft.ServiceBus/Namespaces/Queues',
        apiVersion: '2021-11-01',
        name: "[concat(parameters('namespaceName'), '/', parameters('queueName'))]",
        dependsOn: ["[parameters('namespaceName')]"],
        properties: {}
      }
    ]
  };

  const mainBicep = path.join(dir, 'main.bicep');
  fs.writeFileSync(mainBicep, `
param namespaceName string
param queueName string = 'orders'
@secure()
param adminPassword string
param location string = resourceGroup().location

resource ns 'Microsoft.ServiceBus/namespaces@2021-11-01' = {
  name: namespaceName
  location: location
  sku: {
    name: 'Standard'
    tier: 'Standard'
  }
  tags: {
    secret: adminPassword
  }
  properties: {}
}

resource queue 'Microsoft.ServiceBus/namespaces/queues@2021-11-01' = {
  parent: ns
  name: queueName
  properties: {}
}
`);

  const origPath = path.join(dir, 'original.json');
  const compPath = path.join(dir, 'compiled.json');
  fs.writeFileSync(origPath, JSON.stringify(original));
  execFileSync(bicep, ['build', mainBicep, '--outfile', compPath], { stdio: 'pipe' });

  const casesPath = path.join(dir, 'cases.json');
  fs.writeFileSync(casesPath, JSON.stringify({
    syntheticSecureParameters: ['adminPassword'],
    cases: [
      { name: 'defaults-1', parameters: { namespaceName: 'sbAlpha1', adminPassword: 'PLACEHOLDER_SECURE_VALUE' }, context: ctx1 },
      { name: 'explicit-1', parameters: { namespaceName: 'sbAlpha2', queueName: 'events', adminPassword: 'PLACEHOLDER_SECURE_VALUE', location: 'centralus' }, context: ctx1 },
      { name: 'defaults-2', parameters: { namespaceName: 'sbBeta1', adminPassword: 'PLACEHOLDER_SECURE_VALUE' }, context: ctx2 }
    ]
  }));

  await runSnapshotCases(origPath, compPath, casesPath, bicep);

  // Negative: removing dependsOn must fail equivalence
  const mutated = JSON.parse(fs.readFileSync(compPath, 'utf8'));
  mutated.resources[1].dependsOn = [];
  const mutatedPath = path.join(dir, 'mutated.json');
  fs.writeFileSync(mutatedPath, JSON.stringify(mutated));
  await assert.rejects(
    runSnapshotCases(origPath, mutatedPath, casesPath, bicep),
    /differs from the original ARM template/
  );
});
