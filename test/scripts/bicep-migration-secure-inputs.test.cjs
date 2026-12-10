const assert = require('node:assert/strict');
const { test } = require('node:test');
const { prepareSnapshotTemplates } = require('../../.github/scripts/bicep-migration/snapshot-arm-equivalence.cjs');

function fixture() {
  const original = {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    contentVersion: '1.0.0.0',
    parameters: {
      password: { type: 'securestring', defaultValue: 'PLACEHOLDER_SECURE_DEFAULT', minLength: 8 },
      credentials: { type: 'secureobject', metadata: { description: 'Fixture credentials' } },
      name: { type: 'string', defaultValue: 'sample' }
    },
    resources: [{
      type: 'Microsoft.Example/resources', apiVersion: '2020-01-01', name: "[parameters('name')]",
      properties: { password: "[parameters('password')]", credentials: "[parameters('credentials')]" }
    }]
  };
  return {
    original, compiled: structuredClone(original), names: ['password', 'credentials'],
    cases: ['alpha', 'beta', 'gamma'].map(name => ({
      name, parameters: {
        password: 'PLACEHOLDER_SECURE_VALUE',
        credentials: { token: 'PLACEHOLDER_SECURE_VALUE' }
      }
    }))
  };
}

test('evaluates secure fixtures without mutating artifacts or exposing secure defaults', () => {
  const data = fixture();
  const before = structuredClone(data);
  const templates = prepareSnapshotTemplates(data.original, data.compiled, data.cases, data.names);
  for (const template of templates) {
    assert.deepStrictEqual(template.parameters.password, { type: 'string', minLength: 8 });
    assert.deepStrictEqual(template.parameters.credentials,
      { type: 'object', metadata: { description: 'Fixture credentials' } });
    assert.deepStrictEqual(template.parameters.name, data.original.parameters.name);
    assert.deepStrictEqual(template.resources, data.original.resources);
  }
  assert.deepStrictEqual(data, before);
});

test('requires an exact, explicit declaration of synthetic secure parameters', () => {
  const data = fixture();
  for (const names of [undefined, [], ['password'], ['password', 'credentials', 'name'],
    ['password', 'credentials', 'password'], 'password', [null]]) {
    assert.throws(() => prepareSnapshotTemplates(data.original, data.compiled, data.cases, names),
      /syntheticSecureParameters/);
  }
});

test('requires a value for every secure parameter in every case, even with defaults', () => {
  const data = fixture();
  delete data.cases[1].parameters.password;
  assert.throws(() => prepareSnapshotTemplates(data.original, data.compiled, data.cases, data.names),
    /beta: explicitly supply synthetic secure parameter password/);
});

test('rejects secure fixture values with the wrong type', () => {
  for (const [parameter, values] of [['password', [null, 42, {}]], ['credentials', [null, [], 'token']]]) {
    for (const value of values) {
      const data = fixture();
      data.cases[2].parameters[parameter] = value;
      assert.throws(() => prepareSnapshotTemplates(data.original, data.compiled, data.cases, data.names),
        /gamma: synthetic secure parameter .* has the wrong type/);
    }
  }
});

test('checks original contracts before changing secure types or removing defaults', () => {
  const data = fixture();
  data.compiled.parameters.password.type = 'string';
  assert.throws(() => prepareSnapshotTemplates(data.original, data.compiled, data.cases, data.names),
    /Parameter contracts differ/);
  data.compiled = structuredClone(data.original);
  data.compiled.parameters.password.defaultValue = 'PLACEHOLDER_DIFFERENT_SECURE_DEFAULT';
  assert.throws(() => prepareSnapshotTemplates(data.original, data.compiled, data.cases, data.names),
    /Parameter contracts differ/);
});

test('does not allow fixture declarations to change ordinary parameter handling', () => {
  const data = fixture();
  delete data.original.parameters.password;
  delete data.original.parameters.credentials;
  data.compiled = structuredClone(data.original);
  assert.deepStrictEqual(prepareSnapshotTemplates(data.original, data.compiled, data.cases),
    [data.original, data.compiled]);
  assert.throws(() => prepareSnapshotTemplates(data.original, data.compiled, data.cases, ['name']),
    /syntheticSecureParameters/);
});
