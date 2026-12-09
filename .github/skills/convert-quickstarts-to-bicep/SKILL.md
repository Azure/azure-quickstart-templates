---
name: convert-quickstarts-to-bicep
description: Convert a bounded batch of JSON-only Azure quickstarts to idiomatic Bicep, preserve original baselines, prove equivalence, and update the migration checklist.
---

# Convert quickstarts to Bicep

Use this workflow for additional batches in this repository. Read
`1-CONTRIBUTION-GUIDE/bicep-migration.md`, the Bicep section of
`1-CONTRIBUTION-GUIDE/README.md`, and the current equivalence scripts before starting.
The checklist is the persistent record of decisions, counts, warnings, and blockers.

## Scope and stopping rules

- Treat the requested batch size as a target, never a reason to weaken evidence.
- Select JSON-only sample roots with adjacent `metadata.json`, `README.md`, and
  `azuredeploy.json`, but no `main.bicep`. Do not mistake prereqs for separate samples.
- Start with a small ranked shortlist. Reuse recorded results for unchanged
  candidates instead of repeatedly decompiling every remaining sample.
- Stop and report partial completion when equivalence cannot be established.
  Leave blocked samples unchanged and record the precise mismatch.
- Do not deploy to Azure or invent deployment metadata. Accepted equivalence
  evidence replaces deployment evidence for this migration.

## Preserve the original before conversion

1. Inspect the worktree and preserve unrelated changes.
2. Record the original Git revision and sample path. Copy the original JSON
   byte-for-byte to a unique `test/bicep/` baseline directory. Do not move it:
   the sample must retain a checked-in, generated `azuredeploy.json`.
3. Verify that the copy matches `git show <revision>:<sample>/azuredeploy.json`.
   For a new contribution, also compare it with the original on the PR base:
   a contributor-selected revision alone does not establish that the PR
   preserves the template it replaces.
4. Add the sample and baseline paths to `test/bicep/conversions.json`.
   Its current `baselineRevision` is shared by every entry. Do not change that
   revision to accommodate one new sample without revalidating all existing
   baselines. If the new original differs at that revision, report the limitation
   and establish per-entry provenance before proceeding.

Never generate an "original" baseline from decompiled Bicep, and never update an
original or snapshot baseline to make a failing conversion pass.

## Convert and follow repository style

Use the standalone compiler version and checksum pinned in
`.github/workflows/bicep-conversion-equivalence.yml`; do not upgrade the shared
installation. Work in a task-local directory when trying candidates.

```sh
bicep decompile <sample>/azuredeploy.json --outfile <temporary-directory>/main.bicep
```

Inspect the result, not just its build status:

- Use descriptive, short camel-case resource symbols, decorators, standard
  declaration order, and Bicep formatting.
- Preserve public parameter/output names, descriptions, constraints, defaults,
  API versions, resource properties, and existing behavior.
- Do not fix spelling, modernize APIs, or change security settings during conversion.
- Preserve an explicit `concat` when necessary for strict emitted-expression
  equality. Do not replace it with interpolation merely to remove a lint warning.
- Keep warnings visible and explain necessary style exceptions in the checklist.
  Missing original parameter descriptions cannot be invented without changing
  parameter metadata.

For example, `concat(galleryName, '/', imageName)` can preserve the original ARM
expression, while `'${galleryName}/${imageName}'` may emit a different `format`
expression. Neither a successful build nor a cleaner-looking source proves equality.

## Gate A: strict equality first

Build to temporary output, outside the sample directory:

```sh
bicep build <candidate>/main.bicep --outfile <temporary-directory>/compiled.json
node .github/scripts/compare-arm-templates.cjs \
  <baseline>/original.json <temporary-directory>/compiled.json
```

This gate ignores JSON formatting, object-key order, and narrowly allowlisted
root Bicep generator metadata only. It preserves array order and exact numeric
tokens. Do not add general normalization, ignore casing, drop empty sections,
or suppress differences to increase the acceptance count.

If it passes, no snapshots are needed. Record this as **strict equality**.

## Gate B: reviewed multi-input snapshots

Use this fallback only when strict equality fails for a reviewed, understood
representation difference. Read `.github/scripts/snapshot-arm-equivalence.cjs`
for its actual supported shapes and rejection rules.

1. Specify synthetic, nonsecret cases before changing the original. Include
   omitted defaults, explicit overrides, alternatives, allowed values, relevant
   boundaries, and at least two distinct deployment contexts.
2. Use valid, representative inputs. Distinguish similarly named parameters:
   assigning both gallery and image names the same value can hide a swap.
   Perturb such parameters independently, not only together.
3. Cover Boolean combinations and zero/one/many array inputs where relevant.
   If branches or evaluation cannot be adequately covered, block the conversion.
4. Store cases in `<baseline>/snapshots/cases.json`. Each case has a unique name,
   a `parameters` object, and an explicit `context` containing `tenantId`,
   `subscriptionId`, `resourceGroup`, `location`, and `deploymentName`.
5. Generate new baselines using the original JSON, never the converted template:

```sh
node .github/scripts/snapshot-arm-equivalence.cjs \
  <baseline>/original.json <temporary-directory>/compiled.json \
  <baseline>/snapshots/cases.json <pinned-bicep> --create-baselines
```

Baseline creation refuses to overwrite an existing snapshot. Normal validation
omits `--create-baselines` and leaves committed fixtures unchanged.

The helper independently checks parameter/output contracts, functions, content
version, and user metadata. It adds a synthetic output for resource identities
and dependency edges because native snapshots omit dependencies. Only synthetic
edge order is canonicalized; resource data and user output arrays retain order.
Diagnostics, unresolved values, incomplete resource prediction, unsupported
scopes/shapes, and lossy numeric parsing are blockers.

Add the snapshots directory to the manifest entry:

```json
{
  "path": "quickstarts/microsoft.example/example",
  "baseline": "test/bicep/microsoft.example/example/original.json",
  "snapshots": "test/bicep/microsoft.example/example/snapshots"
}
```

Record this as **snapshot-covered equivalence**, with the exact scenario count
and limitations. Multiple matching snapshots are evidence for those inputs,
not universal proof for every possible deployment.

## Finish and validate a coherent batch

- Only after a gate passes, add the reviewed `main.bicep` and generate the
  sample's `azuredeploy.json` with the pinned compiler. Check in both files.
  Keep the separate, byte-for-byte original under `test/bicep/`; never overwrite
  that proof fixture with generated output.
- Update the sample README's Bicep badge and retain both Bicep and JSON language
  tags. Keep deployment links targeting the checked-in generated JSON.
- The batch runner requires the checked-in `azuredeploy.json` to match fresh
  compiler output byte-for-byte, in addition to the selected equivalence gate.
- Update the checklist table with gate, provenance, coverage, warnings, actual
  commands/results, blocked candidates, and accurate inventory counts.
- Do not rerun expensive snapshot suites for documentation-only edits. For code
  changes, run the smallest relevant tests, then the batch runner where needed:

```sh
BICEP=<pinned-bicep> node --test \
  test/scripts/compare-arm-templates.test.cjs \
  test/scripts/snapshot-arm-equivalence.test.cjs
bash .github/scripts/test-bicep-conversions.sh <pinned-bicep>
```

Verify meaningful negative cases when extending the gate: property, output, or
dependency mutations must fail without modifying baselines.

For PRs, inspect and preserve the repository PR template. Include the checklist,
manifest, immutable originals, source changes, and reproducible validation
results. Clearly separate strict matches, snapshot-covered matches, and blockers.
General deployment/multi-sample CI currently has separate gates; a manifest
entry or PR label is not sufficient to bypass them. Any exemption must be tied
to verified conversion-only changes and a successful equivalence check for the
exact PR head.
