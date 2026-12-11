const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { test } = require('node:test');

const {
  canonicalizeParameterDefaultExpression,
  canonicalizeRuntimeExpression,
  collectEscapedLiterals
} = require('../arm-expression-utils.cjs');
const {
  normalizeArmResourceIdTypes,
  runSnapshotCases
} = require('../snapshot-arm-equivalence.cjs');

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

test('canonicalizeRuntimeExpression matches concat vs format and normalizes resource IDs', () => {
  const a = canonicalizeRuntimeExpression(
    "[concat('https://', 'akv1', environment().suffixes.keyVaultDns)]",
    normalizeArmResourceIdTypes
  );
  const b = canonicalizeRuntimeExpression(
    "[format('https://{0}{1}', 'akv1', environment().suffixes.keyvaultDns)]",
    normalizeArmResourceIdTypes
  );
  assert.equal(a, b);

  const refA = canonicalizeRuntimeExpression(
    "[concat('ssh ', 'user1', '@', reference('/subscriptions/sub1/resourceGroups/rg1/providers/Microsoft.Network/PublicIPAddresses/pip1', '2020-05-01').dnsSettings.fqdn)]",
    normalizeArmResourceIdTypes
  );
  const refB = canonicalizeRuntimeExpression(
    "[format('ssh {0}@{1}', 'user1', reference('/subscriptions/sub1/resourceGroups/rg1/providers/Microsoft.Network/publicIPAddresses/pip1', '2020-05-01').dnsSettings.fqdn)]",
    normalizeArmResourceIdTypes
  );
  assert.equal(refA, refB);

  const refDifferentApi = canonicalizeRuntimeExpression(
    "[format('ssh {0}@{1}', 'user1', reference('/subscriptions/sub1/resourceGroups/rg1/providers/Microsoft.Network/publicIPAddresses/pip1', '2021-02-01').dnsSettings.fqdn)]",
    normalizeArmResourceIdTypes
  );
  assert.notEqual(refA, refDifferentApi);
});

test('canonicalizeRuntimeExpression treats zero-argument Boolean calls as literals', () => {
  const canonicalize = condition => canonicalizeRuntimeExpression(
    `[if(${condition}, reference('primary').value, reference('secondary').value)]`,
    normalizeArmResourceIdTypes
  );

  assert.equal(canonicalize('TrUe()'), canonicalize('true'));
  assert.equal(canonicalize('false()'), canonicalize('false'));
  assert.notEqual(canonicalize('true()'), canonicalize('false()'));
  assert.throws(() => canonicalize('true(1)'), /Disallowed unresolved function "true"/);
  assert.throws(() => canonicalize('false(1)'), /Disallowed unresolved function "false"/);
});

test('canonicalizeRuntimeExpression rejects disallowed unresolved functions and escaped literal collisions', () => {
  for (const expr of [
    "[parameters('secret')]",
    "[variables('foo')]",
    "[externalInputs('param1_0')]",
    "[deployment().properties.templateLink.uri]",
    "[unknown()]",
    "[concat('a', 'b')]"
  ]) {
    assert.throws(() => canonicalizeRuntimeExpression(expr, normalizeArmResourceIdTypes));
  }
  assert.throws(
    () => canonicalizeRuntimeExpression('[true()]', normalizeArmResourceIdTypes),
    /without an allowed runtime function/
  );

  const escaped = collectEscapedLiterals({ resources: [{ tags: { v: '[[environment().suffixes.storage]' } }] });
  assert.throws(
    () => canonicalizeRuntimeExpression('[environment().suffixes.storage]', normalizeArmResourceIdTypes, escaped),
    /collides with an escaped template literal/
  );
});

test('native snapshot: condition (true/false), copy (0/1/2), and dependsOn copy loop name', async t => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'tier2-cond-copy-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));

  const original = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    contentVersion: '1.0.0.0',
    parameters: {
      deployStorage: { type: 'bool' },
      diskCount: { type: 'int' }
    },
    resources: [
      {
        condition: "[parameters('deployStorage')]",
        type: 'Microsoft.Storage/storageAccounts',
        apiVersion: '2023-05-01',
        name: 'optstorage1',
        location: 'eastus',
        sku: { name: 'Standard_LRS' },
        kind: 'StorageV2',
        properties: {}
      },
      {
        type: 'Microsoft.Compute/disks',
        apiVersion: '2023-04-02',
        name: "[concat('disk-', copyIndex())]",
        location: 'eastus',
        copy: { name: 'diskCopy', count: "[parameters('diskCount')]" },
        properties: { creationData: { createOption: 'Empty' }, diskSizeGB: 32 }
      },
      {
        type: 'Microsoft.Network/publicIPAddresses',
        apiVersion: '2023-05-01',
        name: 'pip1',
        location: 'eastus',
        dependsOn: ['diskCopy'],
        properties: { publicIPAllocationMethod: 'Static' }
      }
    ]
  };

  const mainBicep = path.join(dir, 'main.bicep');
  fs.writeFileSync(mainBicep, `
param deployStorage bool
param diskCount int

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = if (deployStorage) {
  name: 'optstorage1'
  location: 'eastus'
  sku: { name: 'Standard_LRS' }
  kind: 'StorageV2'
  properties: {}
}

resource disks 'Microsoft.Compute/disks@2023-04-02' = [for i in range(0, diskCount): {
  name: 'disk-\${i}'
  location: 'eastus'
  properties: {
    creationData: { createOption: 'Empty' }
    diskSizeGB: 32
  }
}]

resource pip 'Microsoft.Network/publicIPAddresses@2023-05-01' = {
  name: 'pip1'
  location: 'eastus'
  dependsOn: [disks]
  properties: { publicIPAllocationMethod: 'Static' }
}
`);
  const origPath = path.join(dir, 'original.json');
  const compPath = path.join(dir, 'compiled.json');
  fs.writeFileSync(origPath, JSON.stringify(original));
  execFileSync(bicep, ['build', mainBicep, '--outfile', compPath], { stdio: 'pipe' });

  const casesPath = path.join(dir, 'cases.json');
  fs.writeFileSync(casesPath, JSON.stringify({
    cases: [
      { name: 'false-zero', parameters: { deployStorage: false, diskCount: 0 }, context: ctx1 },
      { name: 'true-two', parameters: { deployStorage: true, diskCount: 2 }, context: ctx1 },
      { name: 'false-one', parameters: { deployStorage: false, diskCount: 1 }, context: ctx2 }
    ]
  }));

  await runSnapshotCases(origPath, compPath, casesPath, bicep);
});

test('native snapshot: resource scope (relative ARM scope vs Bicep resourceId scope)', async t => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'tier2-scope-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));

  const original = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    contentVersion: '1.0.0.0',
    parameters: {
      workspaceName: { type: 'string' },
      ruleName: { type: 'string' }
    },
    resources: [
      {
        type: 'Microsoft.SecurityInsights/automationRules',
        apiVersion: '2022-07-01-preview',
        name: "[parameters('ruleName')]",
        scope: "[concat('Microsoft.OperationalInsights/workspaces/', parameters('workspaceName'))]",
        properties: {
          displayName: 'Test Rule',
          order: 1,
          triggeringLogic: { isEnabled: true, triggersOn: 'Incidents', triggersWhen: 'Created' },
          actions: []
        }
      }
    ]
  };
  const mainBicep = path.join(dir, 'main.bicep');
  fs.writeFileSync(mainBicep, `
param workspaceName string
param ruleName string

resource ws 'Microsoft.OperationalInsights/workspaces@2022-10-01' existing = {
  name: workspaceName
}

resource rule 'Microsoft.SecurityInsights/automationRules@2022-07-01-preview' = {
  name: ruleName
  scope: ws
  properties: {
    displayName: 'Test Rule'
    order: 1
    triggeringLogic: { isEnabled: true, triggersOn: 'Incidents', triggersWhen: 'Created' }
    actions: []
  }
}
`);
  const origPath = path.join(dir, 'original.json');
  const compPath = path.join(dir, 'compiled.json');
  fs.writeFileSync(origPath, JSON.stringify(original));
  execFileSync(bicep, ['build', mainBicep, '--outfile', compPath], { stdio: 'pipe' });

  const casesPath = path.join(dir, 'cases.json');
  fs.writeFileSync(casesPath, JSON.stringify({
    cases: [
      { name: 'case-1', parameters: { workspaceName: 'ws-a', ruleName: '11111111-1111-1111-1111-111111111111' }, context: ctx1 },
      { name: 'case-2', parameters: { workspaceName: 'ws-b', ruleName: '22222222-2222-2222-2222-222222222222' }, context: ctx1 },
      { name: 'case-3', parameters: { workspaceName: 'ws-c', ruleName: '33333333-3333-3333-3333-333333333333' }, context: ctx2 }
    ]
  }));

  await runSnapshotCases(origPath, compPath, casesPath, bicep);
});

test('native snapshot: runtime environment().suffixes and reference() expressions + negative mutation guard', async t => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'tier2-runtime-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));

  const original = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    contentVersion: '1.0.0.0',
    parameters: {
      akvName: { type: 'string' },
      pipName: { type: 'string' },
      adminUsername: { type: 'string' }
    },
    resources: [
      {
        type: 'Microsoft.Network/publicIPAddresses',
        apiVersion: '2020-05-01',
        name: "[parameters('pipName')]",
        location: 'eastus',
        properties: { publicIPAllocationMethod: 'Dynamic' },
        tags: {
          vaultUrl: "[concat('https://', parameters('akvName'), environment().suffixes.keyVaultDns)]"
        }
      }
    ],
    outputs: {
      sshCommand: {
        type: 'string',
        value: "[concat('ssh ', parameters('adminUsername'), '@', reference(resourceId('Microsoft.Network/publicIPAddresses', parameters('pipName')), '2020-05-01').dnsSettings.fqdn)]"
      }
    }
  };

  const mainBicep = path.join(dir, 'main.bicep');
  fs.writeFileSync(mainBicep, `
param akvName string
param pipName string
param adminUsername string

resource pip 'Microsoft.Network/publicIPAddresses@2020-05-01' = {
  name: pipName
  location: 'eastus'
  properties: {
    publicIPAllocationMethod: 'Dynamic'
  }
  tags: {
    vaultUrl: 'https://\${akvName}\${environment().suffixes.keyvaultDns}'
  }
}

output sshCommand string = 'ssh \${adminUsername}@\${pip.properties.dnsSettings.fqdn}'
`);

  const origPath = path.join(dir, 'original.json');
  const compPath = path.join(dir, 'compiled.json');
  fs.writeFileSync(origPath, JSON.stringify(original));
  execFileSync(bicep, ['build', mainBicep, '--outfile', compPath], { stdio: 'pipe' });

  const casesPath = path.join(dir, 'cases.json');
  fs.writeFileSync(casesPath, JSON.stringify({
    cases: [
      { name: 'case-1', parameters: { akvName: 'kv1', pipName: 'pip1', adminUsername: 'user1' }, context: ctx1 },
      { name: 'case-2', parameters: { akvName: 'kv2', pipName: 'pip2', adminUsername: 'user2' }, context: ctx1 },
      { name: 'case-3', parameters: { akvName: 'kv3', pipName: 'pip3', adminUsername: 'user3' }, context: ctx2 }
    ]
  }));

  await runSnapshotCases(origPath, compPath, casesPath, bicep);

  // Negative: mutating literal prefix in runtime expression must fail
  const mutated = JSON.parse(fs.readFileSync(compPath, 'utf8'));
  mutated.resources[0].tags.vaultUrl = mutated.resources[0].tags.vaultUrl.replace('https://', 'http://');
  const mutatedPath = path.join(dir, 'mutated.json');
  fs.writeFileSync(mutatedPath, JSON.stringify(mutated));
  await assert.rejects(
    runSnapshotCases(origPath, mutatedPath, casesPath, bicep),
    /differs from the original ARM template/
  );
});

test('canonicalizeParameterDefaultExpression normalizes function casing, whitespace, and format vs concat', () => {
  assert.equal(
    canonicalizeParameterDefaultExpression('[uniquestring(resourceGroup().id)]'),
    canonicalizeParameterDefaultExpression('[uniqueString(resourceGroup().id)]')
  );
  assert.equal(
    canonicalizeParameterDefaultExpression('[resourcegroup().name]'),
    canonicalizeParameterDefaultExpression('[resourceGroup().name]')
  );
  assert.equal(
    canonicalizeParameterDefaultExpression("[concat('sa',uniqueString(resourceGroup().id))]"),
    canonicalizeParameterDefaultExpression("[format('sa{0}', uniqueString(resourceGroup().id))]")
  );
  // Literal defaults and string prefixes remain exact
  assert.notEqual(
    canonicalizeParameterDefaultExpression('Standard_LRS'),
    canonicalizeParameterDefaultExpression('standard_lrs')
  );
  assert.notEqual(
    canonicalizeParameterDefaultExpression("[concat('sa',uniqueString(resourceGroup().id))]"),
    canonicalizeParameterDefaultExpression("[concat('SA', uniqueString(resourceGroup().id))]")
  );
});

test('native snapshot: already-qualified nested child resource type/name matches compiled Bicep child', async t => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'tier2-qualified-child-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));

  const original = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    contentVersion: '1.0.0.0',
    parameters: {
      namespaceName: { type: 'string', defaultValue: "[concat('ns',uniquestring(resourceGroup().id))]" },
      ruleName: { type: 'string', defaultValue: 'rule1' }
    },
    resources: [
      {
        type: 'Microsoft.Relay/Namespaces',
        apiVersion: '2017-04-01',
        name: "[parameters('namespaceName')]",
        location: 'eastus',
        resources: [
          {
            type: 'Microsoft.Relay/namespaces/authorizationRules',
            apiVersion: '2017-04-01',
            name: "[concat(parameters('namespaceName'), '/', parameters('ruleName'))]",
            dependsOn: ["[resourceId('Microsoft.Relay/namespaces', parameters('namespaceName'))]"],
            properties: { rights: ['Listen'] }
          }
        ]
      }
    ]
  };

  const mainBicep = path.join(dir, 'main.bicep');
  fs.writeFileSync(mainBicep, `
param namespaceName string = 'ns\${uniqueString(resourceGroup().id)}'
param ruleName string = 'rule1'

resource ns 'Microsoft.Relay/Namespaces@2017-04-01' = {
  name: namespaceName
  location: 'eastus'
}

resource rule 'Microsoft.Relay/namespaces/authorizationRules@2017-04-01' = {
  parent: ns
  name: ruleName
  properties: {
    rights: ['Listen']
  }
}
`);

  const origPath = path.join(dir, 'original.json');
  const compPath = path.join(dir, 'compiled.json');
  fs.writeFileSync(origPath, JSON.stringify(original));
  execFileSync(bicep, ['build', mainBicep, '--outfile', compPath], { stdio: 'pipe' });

  const casesPath = path.join(dir, 'cases.json');
  fs.writeFileSync(casesPath, JSON.stringify({
    cases: [
      { name: 'defaults-1', parameters: {}, context: ctx1 },
      { name: 'override-1', parameters: { namespaceName: 'customns', ruleName: 'customrule' }, context: ctx1 },
      { name: 'defaults-2', parameters: {}, context: ctx2 }
    ]
  }));

  await runSnapshotCases(origPath, compPath, casesPath, bicep);
});

test('native snapshot: inline nested deployment vs Bicep module (cross-RG + dependsOn + negative guard)', async t => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'tier2-nested-deployment-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));

  const original = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    contentVersion: '1.0.0.0',
    parameters: {
      targetRg: { type: 'string' },
      storageName: { type: 'string' },
      pipName: { type: 'string' }
    },
    resources: [
      {
        type: 'Microsoft.Resources/deployments',
        apiVersion: '2020-06-01',
        name: 'deployStorage',
        resourceGroup: "[parameters('targetRg')]",
        properties: {
          mode: 'Incremental',
          template: {
            $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
            contentVersion: '1.0.0.0',
            resources: [
              {
                type: 'Microsoft.Storage/storageAccounts',
                apiVersion: '2023-05-01',
                name: "[parameters('storageName')]",
                location: 'eastus',
                sku: { name: 'Standard_LRS' },
                kind: 'StorageV2',
                properties: {}
              }
            ]
          }
        }
      },
      {
        type: 'Microsoft.Network/publicIPAddresses',
        apiVersion: '2023-05-01',
        name: "[parameters('pipName')]",
        location: 'eastus',
        dependsOn: ['deployStorage'],
        properties: { publicIPAllocationMethod: 'Static' }
      }
    ]
  };

  fs.writeFileSync(path.join(dir, 'storage.bicep'), `
param storageName string

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: storageName
  location: 'eastus'
  sku: { name: 'Standard_LRS' }
  kind: 'StorageV2'
  properties: {}
}
`);

  const mainBicep = path.join(dir, 'main.bicep');
  fs.writeFileSync(mainBicep, `
param targetRg string
param storageName string
param pipName string

module deployStorage './storage.bicep' = {
  name: 'deployStorage'
  scope: resourceGroup(targetRg)
  params: {
    storageName: storageName
  }
}

resource pip 'Microsoft.Network/publicIPAddresses@2023-05-01' = {
  name: pipName
  location: 'eastus'
  dependsOn: [
    deployStorage
  ]
  properties: { publicIPAllocationMethod: 'Static' }
}
`);

  const origPath = path.join(dir, 'original.json');
  const compPath = path.join(dir, 'compiled.json');
  fs.writeFileSync(origPath, JSON.stringify(original));
  execFileSync(bicep, ['build', mainBicep, '--outfile', compPath], { stdio: 'pipe' });

  const casesPath = path.join(dir, 'cases.json');
  fs.writeFileSync(casesPath, JSON.stringify({
    cases: [
      { name: 'case-1', parameters: { targetRg: 'other-rg-1', storageName: 'migsa1', pipName: 'pip1' }, context: ctx1 },
      { name: 'case-2', parameters: { targetRg: 'other-rg-2', storageName: 'migsa2', pipName: 'pip2' }, context: ctx1 },
      { name: 'case-3', parameters: { targetRg: 'other-rg-3', storageName: 'migsa3', pipName: 'pip3' }, context: ctx2 }
    ]
  }));

  await runSnapshotCases(origPath, compPath, casesPath, bicep);

  // Negative: mutating inner resource property inside nested deployment must fail
  const mutated = JSON.parse(fs.readFileSync(compPath, 'utf8'));
  const dep = mutated.resources.find(r => r.type === 'Microsoft.Resources/deployments');
  dep.properties.template.resources[0].sku.name = 'Standard_GRS';
  const mutatedPath = path.join(dir, 'mutated.json');
  fs.writeFileSync(mutatedPath, JSON.stringify(mutated));
  await assert.rejects(
    runSnapshotCases(origPath, mutatedPath, casesPath, bicep),
    /differs from the original ARM template/
  );
});

test('native snapshot: languageVersion 2.0 symbolic resources object vs compiled Bicep', async t => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'tier2-symbolic-20-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));

  const original = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    languageVersion: '2.0',
    contentVersion: '1.0.0.0',
    parameters: {
      storageName: { type: 'string' },
      pipName: { type: 'string' }
    },
    resources: {
      storageSym: {
        type: 'Microsoft.Storage/storageAccounts',
        apiVersion: '2023-05-01',
        name: "[parameters('storageName')]",
        location: 'eastus',
        sku: { name: 'Standard_LRS' },
        kind: 'StorageV2',
        properties: {}
      },
      pipSym: {
        type: 'Microsoft.Network/publicIPAddresses',
        apiVersion: '2023-05-01',
        name: "[parameters('pipName')]",
        location: 'eastus',
        dependsOn: ['storageSym'],
        properties: { publicIPAllocationMethod: 'Static' }
      }
    }
  };

  const mainBicep = path.join(dir, 'main.bicep');
  fs.writeFileSync(mainBicep, `
param storageName string
param pipName string

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: storageName
  location: 'eastus'
  sku: { name: 'Standard_LRS' }
  kind: 'StorageV2'
  properties: {}
}

resource pip 'Microsoft.Network/publicIPAddresses@2023-05-01' = {
  name: pipName
  location: 'eastus'
  dependsOn: [
    storage
  ]
  properties: { publicIPAllocationMethod: 'Static' }
}
`);

  const origPath = path.join(dir, 'original.json');
  const compPath = path.join(dir, 'compiled.json');
  fs.writeFileSync(origPath, JSON.stringify(original));
  execFileSync(bicep, ['build', mainBicep, '--outfile', compPath], { stdio: 'pipe' });

  const casesPath = path.join(dir, 'cases.json');
  fs.writeFileSync(casesPath, JSON.stringify({
    cases: [
      { name: 'case-1', parameters: { storageName: 'migsa1', pipName: 'pip1' }, context: ctx1 },
      { name: 'case-2', parameters: { storageName: 'migsa2', pipName: 'pip2' }, context: ctx1 },
      { name: 'case-3', parameters: { storageName: 'migsa3', pipName: 'pip3' }, context: ctx2 }
    ]
  }));

  await runSnapshotCases(origPath, compPath, casesPath, bicep);
});
