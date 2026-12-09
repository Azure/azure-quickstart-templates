#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
bicep=${1:-bicep}
version=$("$bicep" --version)
if [[ "$version" != "Bicep CLI version 0.49.2 ("* ]]; then
  echo "Expected Bicep 0.49.2, got: $version" >&2
  exit 1
fi

manifest=test/bicep/conversions.json
revision=$(jq -er '.baselineRevision' "$manifest")
samples=$(jq -er '.samples[] | [.path, .baseline, (.snapshots // "-")] | @tsv' "$manifest")
output_dir=$(mktemp -d)
trap 'rm -f "$output_dir/original.json" "$output_dir/formatted.bicep" "$output_dir/compiled.json"; rmdir "$output_dir"' EXIT

count=0
while IFS=$'\t' read -r sample baseline snapshots; do
  printf '\nValidating %s\n' "$sample"
  git show "$revision:$sample/azuredeploy.json" > "$output_dir/original.json"
  cmp "$output_dir/original.json" "$baseline"
  "$bicep" lint "$sample/main.bicep"
  "$bicep" format "$sample/main.bicep" --stdout > "$output_dir/formatted.bicep"
  diff -u "$sample/main.bicep" "$output_dir/formatted.bicep"
  "$bicep" build "$sample/main.bicep" --outfile "$output_dir/compiled.json"
  if ! cmp -s "$output_dir/compiled.json" "$sample/azuredeploy.json"; then
    echo "$sample/azuredeploy.json is missing or out of date; regenerate it with the pinned Bicep compiler." >&2
    exit 1
  fi
  if [[ "$snapshots" == "-" ]]; then
    node .github/scripts/compare-arm-templates.cjs "$baseline" "$output_dir/compiled.json"
  else
    node .github/scripts/snapshot-arm-equivalence.cjs \
      "$baseline" "$output_dir/compiled.json" "$snapshots/cases.json" "$bicep"
  fi
  count=$((count + 1))
done <<< "$samples"

printf '\nValidated %s conversions against original revision %s.\n' "$count" "$revision"
