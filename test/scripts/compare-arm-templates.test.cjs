const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const test = require('node:test');

const { assertEquivalentTemplates } = require('../../.github/scripts/compare-arm-templates.cjs');

const baseline = fs.readFileSync(path.join(__dirname,
  '../bicep/availability-set-create-3FDs-20UDs/original.json'), 'utf8');

test('accepts formatting, object-key order, and known Bicep generator metadata only', () => {
  const original = JSON.parse(baseline);
  const compiled = {
    resources: original.resources.map(resource => Object.fromEntries(Object.entries(resource).reverse())),
    parameters: original.parameters,
    metadata: {
      _generator: { name: 'bicep', version: '0.49.2', templateHash: '123' }
    },
    contentVersion: original.contentVersion,
    $schema: original.$schema
  };
  assertEquivalentTemplates(baseline, JSON.stringify(compiled));
});

test('rejects behavior and contract changes', () => {
  const mutations = [
    template => { template.resources[0].properties.platformFaultDomainCount = 2; },
    template => { template.parameters.location.defaultValue = 'eastus'; },
    template => { template.parameters.location.type = 'secureString'; },
    template => { template.resources[0].apiVersion = '2024-07-01'; },
    template => { template.resources[0].dependsOn = []; },
    template => { template.outputs = { location: { type: 'string', value: 'eastus' } }; },
    template => { template.metadata = { description: 'Not compiler metadata' }; },
    template => { template.resources[0].properties.platformFaultDomainCount = '3'; }
  ];
  for (const mutate of mutations) {
    const changed = JSON.parse(baseline);
    mutate(changed);
    assert.throws(() => assertEquivalentTemplates(baseline, JSON.stringify(changed)),
      /Compiled Bicep differs/);
  }
});

test('does not ignore unknown generator fields or nested metadata', () => {
  for (const metadata of [
    { _generator: { name: 'other', version: '1', templateHash: '123' } },
    { _generator: { name: 'bicep', version: '1', templateHash: '123', extra: true } }
  ]) {
    const changed = JSON.parse(baseline);
    changed.metadata = metadata;
    assert.throws(() => assertEquivalentTemplates(baseline, JSON.stringify(changed)));
  }
  const changed = JSON.parse(baseline);
  changed.resources[0].metadata = {
    _generator: { name: 'bicep', version: '1', templateHash: '123' }
  };
  assert.throws(() => assertEquivalentTemplates(baseline, JSON.stringify(changed)));
});

test('preserves array order and exact numeric tokens', () => {
  assert.throws(() => assertEquivalentTemplates('{"resources":[1,2]}', '{"resources":[2,1]}'));
  assert.throws(() => assertEquivalentTemplates('{"value":9007199254740992}', '{"value":9007199254740993}'));
  assert.throws(() => assertEquivalentTemplates('{"value":0.12345678901234567890}', '{"value":0.12345678901234567891}'));
  assert.throws(() => assertEquivalentTemplates('{"value":3}', '{"value":"3"}'));
});

test('rejects non-object template roots', () => {
  for (const value of ['null', '[]', '1', 'true', '"template"']) {
    assert.throws(() => assertEquivalentTemplates(value, value), /must be a JSON object/);
  }
});

test('CLI fails explicitly on changed templates, invalid JSON, or missing arguments', t => {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'arm-equivalence-'));
  t.after(() => fs.rmSync(directory, { recursive: true, force: true }));
  const originalPath = path.join(directory, 'original.json');
  const changedPath = path.join(directory, 'changed.json');
  fs.writeFileSync(originalPath, baseline);
  fs.writeFileSync(changedPath, baseline.replace('"platformFaultDomainCount": 3', '"platformFaultDomainCount": 2'));
  const script = path.join(__dirname, '../../.github/scripts/compare-arm-templates.cjs');
  const compare = (...args) => spawnSync(process.execPath, [script, ...args], { encoding: 'utf8' });

  assert.equal(compare(originalPath, originalPath).status, 0);
  const changed = compare(originalPath, changedPath);
  assert.equal(changed.status, 1);
  assert.match(changed.stderr, /Compiled Bicep differs/);

  fs.writeFileSync(changedPath, '{invalid');
  assert.equal(compare(originalPath, changedPath).status, 1);
  assert.match(compare().stderr, /Usage:/);
});
