# Bicep migration checklist

This is the running checklist for converting JSON-only quickstarts to Bicep.
Update the status, evidence, and decisions as work proceeds. Do not mark a
conversion complete until its equivalence gate passes.

For subsequent batches, use the repository
[convert-quickstarts-to-bicep skill](../.github/skills/convert-quickstarts-to-bicep/SKILL.md).

## Current contribution scope

This contribution includes the equivalence tooling, this checklist, the reusable
skill, and **one example conversion**:
[the availability-set pilot](../quickstarts/microsoft.compute/availability-set-create-3FDs-20UDs/).
The committed manifest and fixtures cover that pilot only. With this contribution
alone, 406 of the original 407 JSON-only quickstarts remain to be converted.

The batch records below preserve local investigation results, not additional
conversions included in this contribution. Another 46 conversions and their
fixtures are prepared locally but remain uncommitted. The local worktree therefore
has 47 conversions and 360 JSON-only quickstarts remaining. Snapshot case counts
refer to those local fixtures, which must accompany their future conversions.

### Pilot contribution validation

Local checks passed on 2026-12-09 using the checksum-verified Bicep 0.49.2
executable (`$bicep` below). The staged manifest contains exactly one sample,
and no follow-up conversion fixtures are staged.

| Command / check | Result |
| --- | --- |
| `BICEP="$bicep" node --test test/scripts/compare-arm-templates.test.cjs test/scripts/snapshot-arm-equivalence.test.cjs` | Passed: 16 tests, none skipped, including real snapshot mutations and missing/stale checked-in JSON failures. |
| `bash .github/scripts/test-bicep-conversions.sh "$bicep"` | Passed with an isolated one-entry test manifest: baseline provenance, lint, formatting, build, generated JSON synchronization, and strict equality. No diagnostics. |
| `bash -n .github/scripts/test-bicep-conversions.sh` | Passed. |
| Workflow YAML parsing with Ruby YAML | Passed. |
| Staged scope and baseline audit | Passed: exactly one quickstart, its preserved original, and the tooling/documentation; original matches pinned Git byte-for-byte. |
| `git diff --cached --check` | Passed. |
| Hosted CI and general deployment-gate integration | Not run / not changed. |

## Contribution proof strategy

Include this checklist, the reusable skill, the conversion manifest, preserved
originals, and any snapshot cases/baselines in the contribution. Reviewers should
be able to reproduce evidence without Azure credentials.

| Requirement | Evidence / status |
| --- | --- |
| Identify proof strength honestly | This contribution registers one strict compiled-template match. Local follow-up work totals 21 strict matches and 26 snapshot-covered conversions; the latter cover 620 scenarios, not every possible input. |
| Anchor the before state | The current runner verifies preserved originals against the pinned Git revision. For new contributions, also verify newly converted originals against the PR base; a PR-controlled revision alone is insufficient provenance. PR-base enforcement is pending. |
| Pin the tools | CI uses a checksum-verified Bicep 0.49.2 executable and Node.js 24. |
| Make results reproducible | The checked-in runner verifies provenance, lint, formatting, compilation, checked-in generated JSON synchronization, and the selected equivalence gate. Tests reject property/output/dependency mutations and missing/stale generated JSON. |
| Protect baseline review | Never overwrite originals or snapshots to make a conversion pass. Changes to proof tooling, inputs, and baselines require explicit review separately from source cleanup. |
| Publish reviewer evidence | Recommend a CI summary per changed sample with original revision/blob, gate, scenario count, result, and any diagnostics. Summary/report artifact generation is pending. |
| Exempt only verified conversions | Recommend waiving deployment evidence only for conversion-only sample diffs with passing equivalence checks for the exact PR head. Parameter files, scripts, prereqs, or behavior changes must retain normal validation. A label, manifest entry, or unchecked assertion is not evidence. CI integration is pending. |
| Keep proof and policy reviews clear | This contribution includes one sample, consistent with the single-sample rule. General deployment gates are unchanged; any future migration-batch or deployment-evidence exemption needs explicit review and CI integration. |

## Acceptance decisions

| Decision | Agreed approach |
| --- | --- |
| Scope | Commit the tooling and one pilot first. Keep the other 46 locally verified conversions for subsequent contributions; 14 further selected candidates remain blocked and unchanged. |
| Primary gate | Compare original ARM JSON with compiled Bicep structurally. Ignore formatting, object-key order, and explicitly allowlisted Bicep generator metadata only. Preserve array order and all other values. |
| Allowed metadata | Only root `metadata._generator` with exactly `name: "bicep"`, a nonempty string `version`, and a nonempty string `templateHash`. Preserve other metadata. |
| Numeric comparison | Preserve numeric tokens to avoid JavaScript rounding hiding differences. Different numeric spellings are conservatively rejected too. The checker requires Node.js 22.3 or later; CI uses Node.js 24. |
| Compiler pin | Use published Bicep 0.49.2 with checksum verification. The initially installed 0.49.14 has no corresponding public release tag and is not the CI pin. |
| Snapshot fallback | Snapshots are unnecessary when strict equality passes. Otherwise use multiple simulated inputs and deployment contexts to make accidental equivalence unlikely. |
| Snapshot coverage | Cover defaults, alternatives, boundaries, conditions, and zero/one/many loop iterations where applicable. Review coverage before conversion. |
| Baseline integrity | Derive baselines from original JSON, record its source revision, and never regenerate them from converted Bicep to make a check pass. |
| Checked-in templates | Keep both `main.bicep` and its generated `azuredeploy.json` in the sample. Copy, do not move, the pre-conversion JSON into the proof fixture. The runner rejects missing or stale generated JSON. |
| Uncertainty | Unsupported evaluation, unexplained differences, or insufficient evidence block conversion. Leave such samples unconverted. Snapshot agreement is evidence for tested inputs, not universal proof. |
| Style | Follow the [Bicep contribution guidance](README.md#bicep-support) and nearby examples. Use meaningful symbolic names and standard formatting. Preserve public parameter/output names and behavior over cosmetic renaming. |
| Change boundaries | No API upgrades, default changes, or unrelated modernization. Expand in explicitly requested batches; the second batch adds 10 samples. |
| Batch style exceptions | Preserve original contracts, metadata, API versions, and ARM expressions even when they trigger Bicep warnings. Keep warnings visible and record them; do not silently modernize the original sample or weaken comparison. |
| Submission | One sample per PR. For this migration, accepted equivalence evidence replaces live Azure deployment and fresh `metadata.json` deployment evidence. Do not request deployments merely to reconfirm a proven-equivalent conversion. Changes without accepted equivalence evidence remain blocked. |
| Deployment CI | The existing general deployment workflows are unchanged. If they require fresh deployment evidence for these conversions, add a narrowly scoped equivalence-based exemption rather than deploying solely to satisfy that gate. |

## Work checklist

| Done | Work item | Current state / evidence |
| --- | --- | --- |
| [x] | Inspect repository conventions and inventory scope | Read contribution guidance and representative Bicep. Counted 407 JSON-only samples under `quickstarts/` before the pilot. |
| [x] | Agree on equivalence policy | Strict compiled-template equality first; multi-input snapshots only as a fallback. |
| [x] | Implement the strict comparison harness | Complete. Dependency-free Node.js checker with six passing tests. |
| [x] | Convert the availability-set pilot | Local conversion complete. Bicep 0.49.2 build is structurally identical to the original, excluding allowlisted generator metadata. Lint and formatting checks pass. |
| [x] | Prove the checker catches regressions | Passing tests reject changed properties, defaults, parameter types, API versions, dependencies, outputs, metadata, array order, and numeric values. CLI mismatch exits nonzero. |
| [x] | Make conversion checks reproducible in CI | The committed manifest registers the pilot. CI pins Bicep 0.49.2 with checksum verification, tests both gates, and runs formatting/lint/build and original-revision baseline checks. Hosted CI has not run. |
| [x] | Decide whether deployment evidence is required | Not required for conversions with accepted equivalence evidence. Existing generic deployment CI may still need a scoped exemption; do not fabricate metadata results. |
| [x] | Prove the snapshot fallback | Real-snapshot integration tests verify original-JSON evaluation and property/output/dependency mutation failures. Local follow-up conversions exercise 620 scenarios; those sample fixtures are not included in this contribution. |
| [x] | Expand to 10 additional samples | Complete locally, not included in this contribution: all 10 pass strict equality. At that stage, 11 conversions were verified and 396 JSON-only quickstarts remained. |
| [ ] | Expand to 50 additional samples | Partially complete: 36 converted and 14 blocked by exact-equivalence failures. Do not convert the blocked selections or weaken the gate to reach 50. |

## Sample tracking

All baselines come from the original sample's `azuredeploy.json` at revision
`270af5de9b6996f2f8e9d3a906dc261d40b637d2`. The
[conversion manifest](../test/bicep/conversions.json) records the pilot's sample
and baseline paths. The other ten rows below are local follow-up work, not
included in this contribution. All 11 rows passed strict compiled-template
equality; snapshots are not needed. Hosted CI remains pending; fresh deployment
evidence is not required by the agreed migration acceptance policy.

| Sample | Batch | Local state | Visible warnings / decisions |
| --- | --- | --- | --- |
| [Availability set: 3 fault domains, 20 update domains](../quickstarts/microsoft.compute/availability-set-create-3FDs-20UDs/) | Pilot | Equality, formatting, lint, build, and baseline provenance passed | No diagnostics. |
| [Compute Gallery](../quickstarts/microsoft.compute/sig-create/) | Additional 10 | Equality, formatting, lint, build, and baseline provenance passed | No diagnostics. |
| [DevTest Lab](../quickstarts/microsoft.devtestlab/dtl-create-lab/) | Additional 10 | Equality, formatting, lint, build, and baseline provenance passed | BCP081: type definitions unavailable for the original API version; retain the API version. |
| [Data Lake Store without encryption](../quickstarts/microsoft.datalakestore/data-lake-store-no-encryption/) | Additional 10 | Equality, formatting, lint, build, and baseline provenance passed | No diagnostics. Preserve the sample's existing encryption behavior. |
| [Service Bus namespace](../quickstarts/microsoft.servicebus/servicebus-create-namespace/) | Additional 10 | Equality, formatting, lint, build, and baseline provenance passed | No diagnostics. |
| [Power BI workspace collection](../quickstarts/microsoft.powerbi/powerbi-workspace-create/) | Additional 10 | Equality, formatting, lint, build, and baseline provenance passed | BCP035: original SKU omits `tier`; adding it would change the template. |
| [Built-in policy assignment](../quickstarts/microsoft.authorization/azurepolicy-assign-builtinpolicy-resourcegroup/) | Additional 10 | Equality, formatting, lint, build, and baseline provenance passed | BCP073: original `properties.scope` is read-only in the type definition; retain it unchanged. |
| [Event Grid resource events to webhook](../quickstarts/microsoft.eventgrid/event-grid-resource-events-to-webhook/) | Additional 10 | Equality, formatting, lint, build, and baseline provenance passed | `use-secure-value-for-secure-inputs`: retain the original nonsecure `endpoint` parameter contract. |
| [Power BI Embedded capacity](../quickstarts/microsoft.powerbidedicated/power-bi-embedded/) | Additional 10 | Equality, formatting, lint, build, and baseline provenance passed | BCP081: type definitions unavailable for the original API version; retain the API version. |
| [Disable encryption on Linux VMSS](../quickstarts/microsoft.compute/decrypt-vmss-linux/) | Additional 10 | Equality, formatting, lint, build, and baseline provenance passed | No diagnostics. Preserve the sample's existing encryption operation. |
| [Key Vault access policy](../quickstarts/microsoft.keyvault/keyvault-add-access-policy/) | Additional 10 | Equality, formatting, lint, build, and baseline provenance passed | `prefer-interpolation`: deliberately retain `concat` so the emitted ARM expression remains exactly equal. |

### Early deferred candidates (historical)

The following early trial decompilations failed the unchanged strict gate. Some were subsequently converted in the batch below using explicit concat preservation or the snapshot fallback; the current batch table takes precedence. These are
not claims that conversion is impossible: revisit manual adjustments or the
multi-input snapshot fallback separately. Do not normalize these differences
away in the strict checker.

| Sample | Difference observed / decision |
| --- | --- |
| [Relay namespace](../quickstarts/microsoft.relay/azure-relay-create-namespace/) | Compiler changes resource type `Namespaces` to `namespaces`, even with the original spelling in Bicep. Removed the trial Bicep file and retained the JSON sample. |
| [Trusted Signing account](../quickstarts/microsoft.codesigning/codesigning-create-account/) | Resource type casing changes. |
| [Gallery image definition](../quickstarts/microsoft.compute/sig-image-definition-create/) | Decompiler rewrites `concat` to `format`; preserving the original expression needs separate review. |
| [Confidential Ledger](../quickstarts/microsoft.confidentialledger/confidential-ledger-create/) | Compilation omits original empty top-level sections. |
| [Service Bus topic](../quickstarts/microsoft.servicebus/servicebus-topic/) | Nested child resource representation changes. |
| [Relay hybrid connection](../quickstarts/microsoft.relay/azure-relay-create-hybridconnection/) | Nested child resource representation changes. |
| [Ultra managed disk](../quickstarts/microsoft.compute/ultra-managed-disk/) | Parameter reference casing changes from `diskMBpsReadWrite` to the declared `diskMbpsReadWrite`. |
| [SQL server with AD-only authentication](../quickstarts/microsoft.sql/sql-logical-server-aad-only-auth/) | Original content version and parameter type casing differ from compiled output. |
| [Existing VMSS autoscale](../quickstarts/microsoft.compute/vmss-scale-existing/) | Resource type casing changes. |
| [App Service Environment v2](../quickstarts/microsoft.web/web-app-asev2-ilb-create/) | Property casing changes from `ipSslAddressCount` to `ipsslAddressCount`. |

## Initial local validation results (historical)

Local validation on 2026-12-09 used Node.js 26.1.0 and a task-local,
checksum-verified Bicep 0.49.2 executable (`$bicep` below). CI selects Node.js 24.
Every preserved original matches its recorded Git source byte-for-byte, and that
revision is available from the upstream repository. Six samples emit the warnings
recorded above; warnings are neither hidden nor treated as evidence of deployment
success.

| Check / command | Result |
| --- | --- |
| `node --test test/scripts/compare-arm-templates.test.cjs` | Passed: six tests, including negative mutation cases and CLI failure behavior. |
| `"$bicep" lint "$sample/main.bicep"` | Passed with no diagnostics. |
| `"$bicep" format "$sample/main.bicep" --stdout` followed by `diff -u` against the source | Passed: no formatting differences. |
| `"$bicep" build "$sample/main.bicep" --outfile "$output_dir/compiled.json"` | Passed. |
| `node .github/scripts/compare-arm-templates.cjs test/bicep/availability-set-create-3FDs-20UDs/original.json "$output_dir/compiled.json"` | Passed: structural equality after allowlisted generator metadata removal only. |
| `git show 270af5de9b6996f2f8e9d3a906dc261d40b637d2:quickstarts/microsoft.compute/availability-set-create-3FDs-20UDs/azuredeploy.json` piped to `cmp` against the preserved original | Passed. |
| Workflow YAML parsing with Ruby YAML and embedded shell syntax checks with `bash -n` | Passed. |
| `git diff --check` | Passed. |
| `bash .github/scripts/test-bicep-conversions.sh "$bicep"` | Passed for all 11 samples: original-revision provenance, lint, formatting, build, and strict equality. Six samples have the visible warnings recorded above. |
| `bash -n .github/scripts/test-bicep-conversions.sh` | Passed. |
| Batch inventory and sample-file checks | Passed: exactly 10 additional conversions, 11 unique manifest entries with Bicep files, preserved originals, README language tags and badges, and 396 JSON-only quickstarts remaining. |
| CI trigger coverage against the conversion manifest | Passed: pull-request and push path filters cover every one of the 11 converted samples. |
| `bash .github/scripts/test-bicep-conversions.sh bicep` with installed Bicep 0.49.14 | Expected failure: rejected the unpinned compiler before validating samples. |
| Hosted GitHub Actions | Not run. |
| Azure deployment and fresh `metadata.json` evidence | Not required for proven-equivalent conversions; not run. |

## Reproducing all conversion checks

Use Node.js 24, Bicep 0.49.2, Git, and jq. Run from the repository root. The batch
runner uses temporary build output and cleans it up on success or failure.
It rejects a different Bicep version and checks each preserved baseline
byte-for-byte against its pinned Git revision.

```sh
git fetch --no-tags --depth=1 origin \
  "$(jq -er '.baselineRevision' test/bicep/conversions.json)"
BICEP=bicep node --test \
  test/scripts/compare-arm-templates.test.cjs \
  test/scripts/snapshot-arm-equivalence.test.cjs
bash .github/scripts/test-bicep-conversions.sh
```

Pass the path to a task-local Bicep 0.49.2 executable as the optional first
argument to the batch runner and as `BICEP` for the tests if it is not the `bicep`
on `PATH`. The real snapshot integration test skips when `BICEP` is not set.

## Local follow-up: batch of 50 additional samples

Status: **36/50 locally converted; 14 blocked and unchanged**. None of these 36 conversions or their fixtures is included in this contribution. Together with the pilot and previous ten, local work totals 47 conversions and 360 remaining JSON-only quickstarts. The 36 passing selections comprise 10 strict-equality conversions and 26 snapshot-covered conversions. Hosted CI remains pending; deployment evidence is not an additional migration acceptance requirement when the equivalence evidence is accepted.

### Snapshot fallback decisions

| Decision | Implementation / limitation |
| --- | --- |
| Baseline source | Snapshots are generated directly from the preserved original ARM JSON at the pinned Git revision, never from a decompilation. CI regenerates original-side snapshots in temporary storage and checks committed baselines before checking converted output. |
| Inputs | Synthetic, nonsecret defaults/overrides/alternatives plus allowed values, numeric and string boundaries, Boolean combinations, and zero/one/many array inputs where applicable. Cases use two distinct simulated tenants, subscriptions, resource groups, deployment names, and locations. Per-sample inputs are recorded in local case files, to be contributed with those samples. Duplicate input/context pairs are removed. |
| Contracts | Parameter contracts (including defaults and metadata), output contracts, template functions, content version, and user template metadata must match independently. Only the known Bicep generator metadata is ignored. |
| Scope | Only resource-group deployment templates using the 2015-01-01 or 2019-04-01 schema are supported. Other deployment scopes remain blocked on this fallback. |
| Dependencies | Native snapshots omit dependency edges. Add a reserved synthetic output to both original and compiled JSON so resource identities and dependencies are evaluated and compared too. Nested resource names/types are expanded. Only synthetic dependency edge order is ignored; actual resource arrays and user outputs still require exact order. |
| Unsupported behavior | Resource copies, conditions, explicit resource scopes, nested deployment resources, unsupported top-level fields, runtime reference/list evaluation, diagnostics, ambiguous unevaluated expressions, and lossy numeric parsing block this fallback. Such samples remain unconverted. |
| Baseline integrity | Normal validation never changes committed snapshots. Explicit baseline creation reads only original JSON and refuses to overwrite an existing baseline. Mutation tests prove property, output, and dependency-only changes fail without changing baselines. |
| Style | Clean up resource symbolic names and formatting; use interpolation on the snapshot path when equivalent. Preserve parameter names (including original casing/typos), descriptions, API versions, and pre-existing behavior even when warnings remain. Missing original parameter descriptions are not invented because that would change the parameter metadata contract. |
| CI coverage | Trigger on all quickstart changes so adding a manifest entry cannot silently omit its path filter. The shared runner selects strict equality or snapshots per manifest entry. |

This batch currently includes **620 distinct snapshot scenarios** across 26 samples. Snapshot agreement covers these inputs and contexts, not every possible deployment; it must not be described as universal proof. Hosted CI remains pending. Accepted equivalence evidence is sufficient for migration acceptance without a live deployment.

| Sample | Gate | Scenarios | State | Warnings / style decisions |
| --- | --- | --- | --- | --- |
| [traffic-manager-add-external-endpoint](../quickstarts/microsoft.network/traffic-manager-add-external-endpoint/) | Strict equality | Not needed | Locally verified; hosted CI pending | `BCP081`, `prefer-interpolation` Retain `concat` to preserve emitted ARM expressions. |
| [machine-learning-compute-attach-aks](../quickstarts/microsoft.machinelearningservices/machine-learning-compute-attach-aks/) | Strict equality | Not needed | Locally verified; hosted CI pending | `prefer-interpolation` Retain `concat` to preserve emitted ARM expressions. |
| [sig-image-definition-create](../quickstarts/microsoft.compute/sig-image-definition-create/) | Strict equality | Not needed | Locally verified; hosted CI pending | `BCP036`, `prefer-interpolation` Retain `concat` to preserve emitted ARM expressions. |
| [machine-learning-compute-attach-adla](../quickstarts/microsoft.machinelearningservices/machine-learning-compute-attach-adla/) | Strict equality | Not needed | Locally verified; hosted CI pending | `prefer-interpolation` Retain `concat` to preserve emitted ARM expressions. |
| [web-app-public-certificate](../quickstarts/microsoft.web/web-app-public-certificate/) | Strict equality | Not needed | Locally verified; hosted CI pending | `BCP187`, `prefer-interpolation` Retain `concat` to preserve emitted ARM expressions. |
| [machine-learning-compute-attach-hdi](../quickstarts/microsoft.machinelearningservices/machine-learning-compute-attach-hdi/) | Strict equality | Not needed | Locally verified; hosted CI pending | `prefer-interpolation` Retain `concat` to preserve emitted ARM expressions. |
| [api-management-create-with-reference-keyvault](../quickstarts/microsoft.apimanagement/api-management-create-with-reference-keyvault/) | Strict equality | Not needed | Locally verified; hosted CI pending | `prefer-interpolation` Retain `concat` to preserve emitted ARM expressions. |
| [default-shared-dashboard](../quickstarts/microsoft.portal/default-shared-dashboard/) | Strict equality | Not needed | Locally verified; hosted CI pending | `BCP036`, `prefer-interpolation` Retain `concat` to preserve emitted ARM expressions. |
| [api-management-create-with-hostname](../quickstarts/microsoft.apimanagement/api-management-create-with-hostname/) | Strict equality | Not needed | Locally verified; hosted CI pending | `prefer-interpolation` Retain `concat` to preserve emitted ARM expressions. |
| [azure-search-create-private-endpoint](../quickstarts/microsoft.search/azure-search-create-private-endpoint/) | Strict equality | Not needed | Locally verified; hosted CI pending | None reported by staged build. |
| [confidential-ledger-create](../quickstarts/microsoft.confidentialledger/confidential-ledger-create/) | Snapshots + contract/dependency checks | 10 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [app-service-managed-certificate-apex](../quickstarts/microsoft.web/app-service-managed-certificate-apex/) | Snapshots + contract/dependency checks | 6 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [sig-image-version-create](../quickstarts/microsoft.compute/sig-image-version-create/) | Snapshots + contract/dependency checks | 10 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [security-group-create](../quickstarts/microsoft.network/security-group-create/) | Snapshots + contract/dependency checks | 10 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [front-door-geo-filtering](../quickstarts/microsoft.network/front-door-geo-filtering/) | Snapshots + contract/dependency checks | 12 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [front-door-waf-clientip](../quickstarts/microsoft.network/front-door-waf-clientip/) | Snapshots + contract/dependency checks | 12 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [vm-sql-existing-autopatching-update](../quickstarts/microsoft.compute/vm-sql-existing-autopatching-update/) | Snapshots + contract/dependency checks | 78 cases (local only) | Locally verified; hosted CI pending | `BCP036` |
| [web-app-python](../quickstarts/microsoft.web/web-app-python/) | Snapshots + contract/dependency checks | 34 cases (local only) | Locally verified; hosted CI pending | `BCP037` |
| [api-management-logs-oms-integration](../quickstarts/microsoft.apimanagement/api-management-logs-oms-integration/) | Snapshots + contract/dependency checks | 28 cases (local only) | Locally verified; hosted CI pending | `BCP174` |
| [front-door-rate-limiting](../quickstarts/microsoft.network/front-door-rate-limiting/) | Snapshots + contract/dependency checks | 20 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [datacollectionrule-create-syslog](../quickstarts/microsoft.insights/datacollectionrule-create-syslog/) | Snapshots + contract/dependency checks | 10 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [ultra-managed-disk](../quickstarts/microsoft.compute/ultra-managed-disk/) | Snapshots + contract/dependency checks | 16 cases (local only) | Locally verified; hosted CI pending | `BCP081` |
| [monitoring-static-metric-alert](../quickstarts/microsoft.insights/monitoring-static-metric-alert/) | Snapshots + contract/dependency checks | 62 cases (local only) | Locally verified; hosted CI pending | `BCP035`, `BCP036` |
| [monitoring-webtest-metric-alert](../quickstarts/microsoft.insights/monitoring-webtest-metric-alert/) | Snapshots + contract/dependency checks | 6 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [servicebus-topic](../quickstarts/microsoft.servicebus/servicebus-topic/) | Snapshots + contract/dependency checks | 12 cases (local only) | Locally verified; hosted CI pending | `BCP037`, `simplify-interpolation` |
| [eventhubs-create-namespace-and-enable-inflate](../quickstarts/microsoft.eventhub/eventhubs-create-namespace-and-enable-inflate/) | Snapshots + contract/dependency checks | 28 cases (local only) | Locally verified; hosted CI pending | `BCP036`, `simplify-interpolation` |
| [monitoring-dynamic-metric-alert](../quickstarts/microsoft.insights/monitoring-dynamic-metric-alert/) | Snapshots + contract/dependency checks | 64 cases (local only) | Locally verified; hosted CI pending | `BCP036` |
| [aks-azml-targetcompute](../quickstarts/microsoft.containerinstance/aks-azml-targetcompute/) | Snapshots + contract/dependency checks | 32 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [loadbalancer-with-multivip](../quickstarts/microsoft.network/loadbalancer-with-multivip/) | Snapshots + contract/dependency checks | 16 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [vm-sshkey](../quickstarts/microsoft.compute/vm-sshkey/) | Snapshots + contract/dependency checks | 16 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [sql-managed-instance-azure-environment](../quickstarts/microsoft.sql/sql-managed-instance-azure-environment/) | Snapshots + contract/dependency checks | 24 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [nsg-dmz-in-vnet](../quickstarts/microsoft.network/nsg-dmz-in-vnet/) | Snapshots + contract/dependency checks | 24 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [vnet-to-vnet](../quickstarts/microsoft.network/vnet-to-vnet/) | Snapshots + contract/dependency checks | 44 cases (local only) | Locally verified; hosted CI pending | `BCP035` |
| [machine-learning-workspace-monitoring-dashboard](../quickstarts/microsoft.machinelearningservices/machine-learning-workspace-monitoring-dashboard/) | Snapshots + contract/dependency checks | 14 cases (local only) | Locally verified; hosted CI pending | `BCP036`, `BCP037`, `decompiler-cleanup`, `prefer-interpolation` |
| [nic-publicip-dns-vnet](../quickstarts/microsoft.network/nic-publicip-dns-vnet/) | Snapshots + contract/dependency checks | 16 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |
| [loadbalancer-with-nat-rule](../quickstarts/microsoft.network/loadbalancer-with-nat-rule/) | Snapshots + contract/dependency checks | 16 cases (local only) | Locally verified; hosted CI pending | None reported by staged build. |

### Validation status

| Check | Current result |
| --- | --- |
| Strict/snapshot helper unit and real snapshot mutation tests | Passed: 15 tests, including property, output, and dependency-only mutation failures and baseline overwrite refusal. |
| Local conversion validation | Passed: the 45-entry batch runner completed successfully. Both final additions passed the same pinned-compiler provenance, lint, formatting, build, and snapshot checks separately. Eight extra independently distinguishing scenarios also passed, covering all 47 final entries. |
| Hosted CI | Not run. |
| Azure deployment and fresh metadata evidence | Not required when equivalence evidence is accepted; not run. |


### Remaining 14 selected candidates: blocked, left as JSON

These are real snapshot mismatches, not accepted normalizations. They are not
included in the conversion manifest, and their original JSON files remain in place.

| Sample | Exact-equivalence blocker |
| --- | --- |
| [Relay namespace](../quickstarts/microsoft.relay/azure-relay-create-namespace/) | Resource type changes from `Namespaces` to `namespaces`. |
| [Trusted Signing](../quickstarts/microsoft.codesigning/codesigning-create-account/) | Resource type casing changes. |
| [ML DBFS datastore](../quickstarts/microsoft.machinelearningservices/machine-learning-datastore-create-dbfs/) | Property changes from `DataStoreType` to `dataStoreType`. |
| [Event Hub IP filter](../quickstarts/microsoft.eventhub/eventhub-namespace-ipfilter/) | Resource type and property casing change (`IPFilterRules`, `Action`, `FilterName`, `IpMask`). |
| [Service Bus IP filter](../quickstarts/microsoft.servicebus/servicebus-namespace-ipfilter/) | Resource type and property casing change. |
| [Service Bus Premium authorization rule](../quickstarts/microsoft.servicebus/servicebus-pn-ar/) | Authorization-rule type and `Rights` property casing change. |
| [ML file dataset from URL](../quickstarts/microsoft.machinelearningservices/machine-learning-dataset-create-file-from-web-url/) | Property changes from `DatasetType` to `datasetType`. |
| [ML file dataset from relative path](../quickstarts/microsoft.machinelearningservices/machine-learning-dataset-create-file-from-relative-path/) | Property changes from `DatasetType` to `datasetType`. |
| [App Service Environment v2](../quickstarts/microsoft.web/web-app-asev2-ilb-create/) | Property changes from `ipSslAddressCount` to `ipsslAddressCount`. |
| [Event Hub VNet rule](../quickstarts/microsoft.eventhub/eventhub-namespace-vnet/) | Resource type changes from `VirtualNetworkRules` to `virtualnetworkrules`. |
| [Existing VMSS autoscale](../quickstarts/microsoft.compute/vmss-scale-existing/) | Resource type changes from `autoscaleSettings` to `autoscalesettings`. |
| [ML tabular dataset from SQL](../quickstarts/microsoft.machinelearningservices/machine-learning-dataset-create-tabular-from-sql-query/) | Property changes from `DatasetType` to `datasetType`. |
| [ASP app on ASEv2](../quickstarts/microsoft.web/web-app-asp-app-on-asev2-create/) | Evaluated `serverFarmId` and dependency IDs differ in `serverFarms` / `serverfarms` casing. |
| [Migrate project](../quickstarts/microsoft.migrate/migrate-project-create/) | Resource type and dependency IDs change from `MigrateProjects` to `migrateProjects`. |

### Final batch evidence

| Check | Result |
| --- | --- |
| `BICEP=<pinned-0.49.2> node --test test/scripts/compare-arm-templates.test.cjs test/scripts/snapshot-arm-equivalence.test.cjs` | Passed: 15 tests, including real property/output/dependency mutation failures and immutable baseline checks. |
| Snapshot coverage audit | Passed: 620 distinct scenarios across 26 samples, at least two contexts per sample, zero diagnostics, complete resource predictions, and no duplicate input/context pairs. |
| Sample / baseline audit | Passed: exactly 36 additional conversions, 47 unique manifest entries, originals match pinned Git byte-for-byte, Bicep sources and README badges/language tags present, 360 JSON-only quickstarts remain. |
| Workflow YAML, quickstart triggers, shell syntax, and whitespace | Passed. |
| `bash .github/scripts/test-bicep-conversions.sh <pinned-0.49.2>` | Passed for all 45 entries present when launched. The final two additions passed identical targeted checks separately; all 47 entries are covered. |
| Hosted CI | Not run. General deployment gates may need an equivalence-based exemption. |
| Azure deployment | Not required when equivalence evidence is accepted; not run. |
