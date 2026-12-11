const assert = require('node:assert/strict');
const { changedFiles, discoverConversions } = require('./discover-conversions.cjs');

// Classification is not proof: publish this list only after equivalence succeeds.
const revision = process.argv[2];
assert.match(revision ?? '', /^[0-9a-f]{40}$/, 'A full base commit SHA is required.');
const samples = discoverConversions('--base-ref', revision);
const files = changedFiles(revision);
const protectedWorkflowChanged = files.some(file =>
  file.path.split('/').pop() === 'ValidateSampleDeployments.yml');

const eligible = samples.filter(sample => {
  if (protectedWorkflowChanged) return false;
  const allowed = new Map([
    [`${sample}/main.bicep`, 'A'],
    [`${sample}/azuredeploy.json`, 'M'],
    [`${sample}/README.md`, 'M']
  ]);
  const changed = files.filter(file => file.path.startsWith(`${sample}/`));
  return changed.some(file => file.path === `${sample}/azuredeploy.json` && file.status === 'M') &&
    changed.every(file => allowed.get(file.path) === file.status ||
      (file.status === 'A' && file.path.endsWith('.bicep')));
});

console.log(JSON.stringify(eligible));
