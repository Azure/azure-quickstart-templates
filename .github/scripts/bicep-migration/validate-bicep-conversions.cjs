const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const { createBicepRpcClient } = require('./bicep-rpc-client.cjs');
const { assertEquivalentTemplates } = require('./compare-arm-templates.cjs');
const { discoverConversions } = require('./discover-conversions.cjs');
const { runSnapshotCases } = require('./snapshot-arm-equivalence.cjs');

const EXPECTED_BICEP_VERSION = '0.49.2';

function formatDiagnostic(diagnostic) {
  const line = (diagnostic.range?.start?.line ?? 0) + 1;
  const column = (diagnostic.range?.start?.char ?? 0) + 1;
  return `${diagnostic.source}(${line},${column}) : ${diagnostic.level} ${diagnostic.code}: ${diagnostic.message}`;
}

function readOriginalTemplate(mode, source, sample) {
  if (mode === '--base-ref') {
    return execFileSync('git', ['show', `${source}:${sample}/azuredeploy.json`], { encoding: 'utf8' });
  }
  return fs.readFileSync(path.join(source, sample, 'azuredeploy.json'), 'utf8');
}

async function validateConversions(bicep, mode, source) {
  const client = createBicepRpcClient(bicep);
  const outputDir = fs.mkdtempSync(path.join(os.tmpdir(), 'bicep-conversions-'));
  try {
    const { version } = await client.request('bicep/version', {});
    assert.equal(version, EXPECTED_BICEP_VERSION,
      `Expected Bicep ${EXPECTED_BICEP_VERSION}, got: ${version}`);

    const samples = discoverConversions(mode, source);
    if (samples.length === 0) {
      console.log(`No JSON-to-Bicep conversions found against ${mode} ${source}.`);
      return;
    }

    const originalPath = path.join(outputDir, 'azuredeploy.json');
    const compiledPath = path.join(outputDir, 'compiled.json');

    for (const sample of samples) {
      console.log(`\nValidating ${sample}`);
      const originalText = readOriginalTemplate(mode, source, sample);
      const result = await client.request('bicep/compile', { path: path.resolve(sample, 'main.bicep') });
      for (const diagnostic of result.diagnostics ?? []) {
        console.error(formatDiagnostic(diagnostic));
      }
      assert.ok(result.success && typeof result.contents === 'string',
        `Failed to compile ${sample}/main.bicep.`);

      const checkedInPath = path.join(sample, 'azuredeploy.json');
      const compiledBytes = Buffer.from(result.contents, 'utf8');
      if (!fs.existsSync(checkedInPath) || !fs.readFileSync(checkedInPath).equals(compiledBytes)) {
        throw new Error(
          `${sample}/azuredeploy.json is missing or out of date; regenerate it with the pinned Bicep compiler.`
        );
      }

      try {
        assertEquivalentTemplates(originalText, result.contents);
        console.log('ARM templates match (excluding allowlisted generator metadata and parameter defaultvalue casing).');
      } catch (strictError) {
        console.error(strictError.message);
        const casesPath = path.join(
          '.github/scripts/bicep-migration/snapshots',
          sample.replace(/^quickstarts\//, ''),
          'cases.json'
        );
        if (!fs.existsSync(casesPath)) {
          throw new Error(`Strict equality failed and no snapshot cases exist at ${casesPath}.`);
        }
        fs.writeFileSync(originalPath, originalText);
        fs.writeFileSync(compiledPath, compiledBytes);
        await runSnapshotCases(originalPath, compiledPath, casesPath, bicep, client);
      }
    }

    console.log(`\nValidated ${samples.length} conversions against ${mode} ${source}.`);
  } finally {
    client.close();
    fs.rmSync(outputDir, { recursive: true, force: true });
  }
}

if (require.main === module) {
  (async () => {
    const args = process.argv.slice(2);
    assert.equal(args.length, 3,
      'Usage: node validate-bicep-conversions.cjs <bicep> <--base-ref|--original-root> <source>');
    await validateConversions(...args);
  })().catch(error => {
    console.error(error.message);
    process.exitCode = 1;
  });
}

module.exports = { validateConversions };
