const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { execFileSync } = require('node:child_process');

function changedFiles(revision) {
  const fields = execFileSync('git', [
    'diff', '--no-renames', '--name-status', '-z', revision, 'HEAD'
  ], { encoding: 'utf8' }).split('\0');
  const files = [];
  for (let index = 0; index < fields.length - 1; index += 2) {
    files.push({ status: fields[index], path: fields[index + 1] });
  }
  return files;
}

function discoverConversions(mode, source) {
  if (mode === '--base-ref') {
    const originals = new Set(execFileSync('git', [
      'ls-tree', '-r', '--name-only', '-z', source, '--', 'quickstarts/'
    ], { encoding: 'utf8' }).split('\0'));
    return changedFiles(source)
      .filter(file => file.status === 'A' &&
        /^quickstarts\/[^/]+\/[^/]+\/main\.bicep$/.test(file.path))
      .map(file => path.posix.dirname(file.path))
      .filter(sample => originals.has(`${sample}/azuredeploy.json`));
  }

  assert.equal(mode, '--original-root', 'Expected --base-ref or --original-root.');
  const quickstarts = path.join(source, 'quickstarts');
  assert.ok(fs.existsSync(quickstarts), 'Backup root must contain a quickstarts folder.');
  const samples = [];
  for (const provider of fs.readdirSync(quickstarts, { withFileTypes: true })) {
    if (!provider.isDirectory()) continue;
    for (const folder of fs.readdirSync(path.join(quickstarts, provider.name), { withFileTypes: true })) {
      if (!folder.isDirectory()) continue;
      const sample = `quickstarts/${provider.name}/${folder.name}`;
      if (!fs.existsSync(path.join(source, sample, 'main.bicep')) &&
        fs.existsSync(path.join(source, sample, 'azuredeploy.json')) &&
        fs.existsSync(path.join(sample, 'main.bicep'))) {
        samples.push(sample);
      }
    }
  }
  return samples.sort();
}

if (require.main === module) {
  assert.equal(process.argv.length, 4,
    'Usage: node discover-conversions.cjs <--base-ref|--original-root> <source>');
  console.log(JSON.stringify(discoverConversions(process.argv[2], process.argv[3])));
}

module.exports = { changedFiles, discoverConversions };
