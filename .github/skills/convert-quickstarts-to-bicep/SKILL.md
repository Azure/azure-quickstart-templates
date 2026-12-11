---
name: convert-quickstarts-to-bicep
description: Convert batches of JSON-only Azure quickstarts to idiomatic Bicep, preserving original templates and verifying equivalence before accepting each conversion.
---

# Convert quickstarts to Bicep

Used to perform a one-time migration of ARM Template samples to Bicep, with guardrails to ensure the pre-conversion and post-conversion artifacts are semantically equivalent.

For this migration only, check in generated `azuredeploy.json` alongside
`main.bicep`, overriding the contribution guide's instruction to omit it.
Do not change the general contribution guide. Accepted equivalence evidence
replaces live deployment evidence for this migration; do not fabricate metadata.
Equivalence checks do not establish that the original sample works. Conversion
must not imply fresh deployment validation or resolution of pre-existing issues.

## 1. Select a bounded batch

Inspect the worktree and preserve unrelated changes. Choose quickstart sample
folders containing `azuredeploy.json`, `metadata.json`, and `README.md`, but no
`main.bicep`. Do not treat prereq templates as separate samples. Ask the user to pick a set of samples to convert.

Start with simple candidates. Reuse earlier findings for unchanged candidates
instead of repeatedly scanning or decompiling the entire repository.

Use Node.js 24, Git, jq, and the checksum-verified Bicep executable pinned in
`.github/workflows/bicep-conversion-equivalence.yml`. Use a task-local compiler;
do not replace the shared installation. In the commands below, `$bicep` is its
absolute path. Run commands from the repository root.
Set `$sample` to a selected sample's repository-relative path, such as
`quickstarts/microsoft.compute/availability-set-create-3FDs-20UDs`.

The compiler pin is intentional for the duration of this one-time migration;
it does not need routine updates to follow new Bicep releases. The deployment
workflow uses runner-provided or deployment-recorded versions for a different
purpose. Do not consolidate those installations by making migration checks use
an unpinned compiler. If an upgrade is necessary, update the download checksum
and runner version check together, regenerate affected compiled JSON, and
revalidate snapshot cases against the originals.

When available, the Bicep MCP server can provide much faster equivalents to the
Bicep CLI commands below, such as decompilation and compilation. Discover its
available tools and use them instead of spawning the CLI for each iteration,
keeping generated files in temporary storage and retaining diagnostics. If its
compiler version differs from the pin or cannot be verified, use it for iteration
only; generate the final checked-in JSON and run the shared validation with the
pinned CLI. MCP use does not replace the equivalence checks or shared runner.

### Inventory prerequisites and other templates

Inspect the entire sample, including `prereqs/`, before converting. Do not assume
every template is named `azuredeploy.json`: existing prereqs commonly use
`prereq.azuredeploy.json` and may have `prereq.main.bicep` alongside it.
Identify ARM deployment templates by their `$schema`, not filenames alone.
Files such as `prereq.azuredeploy.parameters.json` and `.settings.json` are not
deployment templates and must not be decompiled.

This workflow's automatic equivalence check covers the root `azuredeploy.json`
and added `main.bicep` only. Preserve prereq templates, parameter files, settings,
scripts, and their paths byte-for-byte, including nonstandard filenames. Check
the full-folder diff after conversion to confirm they are unchanged. Do not
rename a prereq to `azuredeploy.json` or overwrite it with root compiler output.
If prerequisite conversion is needed, report it as separate work: it requires
per-template equivalence checks and is not eligible for the current root-only
CI exemption.

## 2. Back up the original folder for diffing

Before changing a sample, copy its entire folder to a unique temporary location
outside the repository. Include nested files and hidden files so the backup
captures the complete before state.

```sh
backup_dir=$(mktemp -d)
mkdir -p "$backup_dir/$(dirname "$sample")"
cp -Rp "$sample" "$backup_dir/$sample"
```

Keep the backup unchanged and record which sample it belongs to. After conversion,
diff the original and updated folders to review the full set of changes.

For a batch, create one backup root and repeat the folder copy for each sample,
preserving repository-relative paths. The backup is temporary, not a checked-in
artifact. It supports folder diffs and supplies the original `azuredeploy.json`
for local equivalence checks. Do not move or remove the working sample folder.
Delete only the task-created backup once validation and review are complete.

## 3. Convert without changing behavior

Decompile into temporary storage:

```sh
"$bicep" decompile <sample>/azuredeploy.json --outfile <temporary-directory>/main.bicep
```

After decompiling, refactor the Bicep code to match the style of the other .bicep files in this repo, but while preserving user-observable meaning.

Follow nearby Bicep conventions: meaningful camel-case resource symbols,
decorators, declaration order, and standard formatting.

Preserve public parameter/output names, descriptions, constraints, defaults,
API versions, resource properties, and dependencies. Do not fix typos, add
missing descriptions, upgrade APIs, or modernize security settings in this
migration. Keep existing warnings visible and explain necessary exceptions.

Prefer idiomatic Bicep where it preserves equivalence. For example, retain
`concat(galleryName, '/', imageName)` if interpolation would emit a different
ARM expression and prevent strict equality.

After refactoring, verify it still builds with:
```sh
"$bicep" build <temporary-directory>/main.bicep
```

Do not run separate format or lint commands; rely on the decompiler for those.

## 4. Verify equivalence

Use `"$backup_dir/$sample/azuredeploy.json"` as the original locally.
CI reads the original at the same sample path from the PR base commit.
Neither mode reads a checked-in
original fixture or a manifest-selected baseline revision.

Do not overwrite the backup, derive originals from Bicep, or compare generated
output with itself. Keep the sample's original JSON unchanged until verification
is complete.

### First choice: strict compiled-template equality

```sh
node .github/scripts/bicep-migration/compare-arm-templates.cjs \
  "$backup_dir/$sample/azuredeploy.json" <temporary-directory>/main.json
```

If this passes, no snapshots are needed. The comparison ignores formatting,
object-key order, narrowly allowlisted root Bicep generator metadata, and the
parameter property spelling `defaultvalue` versus `defaultValue`. It rejects
parameters containing both spellings. Array order, numeric tokens, expression
strings, other casing, and all other values must match. Do not normalize
additional differences to force a pass.

### Fallback: reviewed multi-input snapshots

Use snapshots only for understood representation differences that fail the
strict check. Read `snapshot-arm-equivalence.cjs` for supported template shapes.
Unsupported evaluation or unexplained differences block the conversion.

Define `<snapshots>` as
`.github/scripts/bicep-migration/snapshots/<provider>/<sample>`.
Snapshot case inputs live under `.github/` so changes receive the
same careful review as the migration validation scripts.
Create `<snapshots>/cases.json` with at least three distinct scenarios
across at least two deployment contexts. Its shape is:

```json
{
  "cases": [
    {
      "name": "defaults-eastus",
      "parameters": {},
      "context": {
        "tenantId": "11111111-1111-1111-1111-111111111111",
        "subscriptionId": "22222222-2222-2222-2222-222222222222",
        "resourceGroup": "migration-rg",
        "location": "eastus",
        "deploymentName": "migration"
      }
    }
  ]
}
```

The example shows one case; add alternatives and another context before running.
Use synthetic, valid inputs covering omitted defaults, explicit overrides,
allowed values, boundaries, and relevant Boolean/array variations. Vary similar
parameters independently: identical gallery and image names could hide a swap.
If meaningful coverage is not possible, leave the sample unchanged.

Native snapshots leave secure parameters unresolved. For templates with secure
parameters, add `"syntheticSecureParameters": ["password", "credentials"]` alongside
`cases`, listing every secure parameter and no others. This is an explicit
declaration that their fixture values are synthetic, not a way to supply real
credentials. Every scenario must override every secure parameter with a synthetic
value of the correct type, even if the original declares a default. Always use
obvious placeholders: `PLACEHOLDER_SECURE_VALUE` for secure strings and, for
example, `{ "token": "PLACEHOLDER_SECURE_VALUE" }` for secure objects. Keep secure
fixture values constant across scenarios; varying them does not need coverage.
Vary non-secure inputs to provide the required distinct scenarios instead.

The helper checks the unchanged original and compiled contracts first, then
evaluates temporary copies with those parameters made non-secure and their
defaults removed. Neither deployment artifact is modified. Secure defaults are
checked structurally, not executed; continue to test omitted non-secure defaults.
Inputs and snapshots contain fixture values in plaintext: never use real secrets
or Key Vault references. Review this declaration and the values carefully.
Unresolved expressions and all other proof failures remain blockers.

Verify equivalence across the scenarios in `cases.json`:

```sh
node .github/scripts/bicep-migration/snapshot-arm-equivalence.cjs \
  "$backup_dir/$sample/azuredeploy.json" <temporary-directory>/main.json \
  <snapshots>/cases.json "$bicep"
```

For each case, the helper evaluates both the original and compiled templates and
compares their predicted resources and dependency outputs directly—no committed
`.snapshot.json` baseline files are required.

The helper also checks contracts and evaluates synthetic resource/dependency
outputs, since native snapshots omit dependency edges. Within snapshot
equivalence:
- ARM resource types (and type segments in resource IDs) and parameter/output
  type names are compared case-insensitively.
- Parameter `defaultvalue` and `defaultValue` spellings are compared equivalently;
  parameters containing both are rejected.
- Legacy `dependsOn` shorthands (bare names, `<type>/<name>`, relative IDs, and
  `copy` loop names) are unambiguously resolved to full resource IDs.
- Valid 4-part original `contentVersion` values are accepted against Bicep's
  `1.0.0.0`.
- Resource `condition`, non-nested resource `copy`, extension `scope`,
  `languageVersion: "2.0"` symbolic `resources` objects, and inline
  `Microsoft.Resources/deployments` (including Bicep `module` deployments) are
  evaluated and checked for completeness; cover both `true`/`false` branches
  and multiple loop counts in `cases.json`. Linked external (`templateLink`)
  nested deployments and `copy` loops on nested deployments remain blockers.
- Residual runtime-only ARM expressions (`reference`, `list*`, `environment`,
  `utcNow`, `newGuid`) wrapped only in pure combinators are canonicalized (for
  example `format` vs. `concat`, or zero-argument `true()` and `false()` vs. Boolean
  literals) and compared, with a collision guard against escaped `[[...` literals.
  Boolean constants do not themselves qualify as runtime functions.
- Parameter `defaultValue` ARM expressions are canonicalized for case-insensitive
  ARM function names, whitespace, and `format` vs. `concat` equivalence while
  preserving literal defaults and property casing verbatim.
- Nested child resources whose `type` already starts with `<parentType>/` are
  treated as already qualified (matching ARM's TemplateEngine) rather than
  double-prefixed in the dependency proof.

Diagnostics, disallowed unresolved expressions (`parameters`, `variables`,
`externalInputs`, `deployment`, `unknown`), ambiguous or unresolved `dependsOn`
targets, nested `Microsoft.Resources/deployments`, nested `copy` loops, and
incomplete predictions remain blockers.
Snapshot agreement is evidence for the tested inputs, not universal proof.

## 5. Register and finish accepted conversions

Only after a gate passes:

1. Put the reviewed `main.bicep` (and any files it depends on) in the sample.
2. Generate its checked-in JSON with the pinned compiler:
   `"$bicep" build <sample>/main.bicep --outfile <sample>/azuredeploy.json`.
3. Add the Bicep README badge and retain both `bicep` and `json` language tags.
   Keep deployment links pointing to the sample's generated JSON.
   Add this note near the top of every converted sample's README, before its
   existing validation badges:

   > **Bicep migration:** This sample was converted from ARM JSON to Bicep with
   > equivalence checks, but was not deployment-validated as part of the migration.
   > Pre-existing issues may remain; this conversion does not confirm that the
   > sample deploys successfully.

   Retain historical test badges and metadata, but do not describe them as fresh
   validation of the conversion.
4. No manifest or shared registration file is needed. CI discovers additions of
   `quickstarts/<provider>/<sample>/main.bicep` where the base commit already
   contains `azuredeploy.json`. Entirely new samples retain normal validation.
   If strict equality fails, the runner looks for `cases.json`
   under `.github/scripts/bicep-migration/snapshots/<provider>/<sample>/`. Different samples have
   independent evidence folders, so concurrent batches do not edit shared data.

Run the shared validation before accepting the batch:

```sh
bash .github/scripts/bicep-migration/test-bicep-conversions.sh \
  "$bicep" --original-root "$backup_dir"
```

The runner discovers local conversions where a backed-up folder has
`azuredeploy.json` but no `main.bicep`, and the working folder now has `main.bicep`.
Back up every selected sample before converting it, preserving repository-relative
paths. It checks compilation, checked-in JSON synchronization, and strict equality
with snapshot fallback for each discovered conversion. It does not run separate
format/lint commands.
CI instead passes `--base-ref "$BASE_REVISION"`, which reads originals from Git
and fails if the base commit or an original template is unavailable.
If verification fails, do not register the candidate as accepted or leave its
generated output replacing the original sample.

## 6. Report the evidence

Use the repository PR template. Include source changes, generated JSON, and any
snapshot `cases.json` files. Do not check in temporary backups
or copies of original templates; CI reproduces the before state from Git.

Prefix direct-conversion PR titles with `[Bicep Migration] `, for example
`[Bicep Migration] Convert Compute Gallery to Bicep`. This explicitly opts into
the migration validation path. PRs without that exact prefix use normal
contribution validation, including conversions bundled with behavior changes.
Do not use the prefix for behavior-changing work.

Report strict matches separately from snapshot-covered conversions. Include
source revision, scenario counts and coverage limits, exact validation commands
and results, warnings, and blocked candidates. Partial completion is preferable
to weakening the gate.
State explicitly that no deployment validation was performed as part of the
migration and that pre-existing sample issues may remain.

Existing deployment and multi-sample CI policies are not automatically bypassed
by this skill. Validate Sample Contributions excludes a discovered conversion only
when the PR has the required title prefix, equivalence passes for the PR head,
and its changes are limited to adding
`main.bicep`, regenerating `azuredeploy.json`, and optionally updating `README.md`.
Other sample changes retain normal validation. The separate ADX deployment
workflow is unchanged. Report conflicting gates; do not invent metadata or use
a label as proof.
