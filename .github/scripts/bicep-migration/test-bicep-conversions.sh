#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "Usage: $0 <bicep> --base-ref <git-revision> | <bicep> --original-root <temporary-backup-root>" >&2
  exit 1
fi

bicep=$1
source_mode=$2
original_source=$3
case "$source_mode" in
  --base-ref)
    ;;
  --original-root)
    original_source=$(cd "$original_source" && pwd -P)
    ;;
  *)
    echo "Expected --base-ref or --original-root, got: $source_mode" >&2
    exit 1
    ;;
esac

cd "$(dirname "${BASH_SOURCE[0]}")/../../.."
if [[ "$source_mode" == "--base-ref" ]]; then
  original_source=$(git rev-parse --verify "$original_source^{commit}")
elif [[ "$original_source/" == "$(pwd -P)/"* ]]; then
  echo "The original backup must be outside the working repository." >&2
  exit 1
fi

version=$("$bicep" --version)
if [[ "$version" != "Bicep CLI version 0.49.2 ("* ]]; then
  echo "Expected Bicep 0.49.2, got: $version" >&2
  exit 1
fi

samples_json=$(node .github/scripts/bicep-migration/discover-conversions.cjs "$source_mode" "$original_source")
samples=$(jq -r '.[]' <<< "$samples_json")
if [[ "$samples_json" == "[]" ]]; then
  echo "No JSON-to-Bicep conversions found against $source_mode $original_source."
  exit 0
fi
output_dir=$(mktemp -d)
trap 'rm -f "$output_dir/azuredeploy.json" "$output_dir/compiled.json"; rmdir "$output_dir"' EXIT

count=0
while IFS= read -r sample; do
  printf '\nValidating %s\n' "$sample"
  if [[ "$source_mode" == "--base-ref" ]]; then
    git show "$original_source:$sample/azuredeploy.json" > "$output_dir/azuredeploy.json"
  else
    cp "$original_source/$sample/azuredeploy.json" "$output_dir/azuredeploy.json"
  fi
  "$bicep" build "$sample/main.bicep" --outfile "$output_dir/compiled.json"
  if ! cmp -s "$output_dir/compiled.json" "$sample/azuredeploy.json"; then
    echo "$sample/azuredeploy.json is missing or out of date; regenerate it with the pinned Bicep compiler." >&2
    exit 1
  fi
  if node .github/scripts/bicep-migration/compare-arm-templates.cjs "$output_dir/azuredeploy.json" "$output_dir/compiled.json"; then
    :
  else
    snapshots=".github/scripts/bicep-migration/snapshots/${sample#quickstarts/}"
    if [[ ! -f "$snapshots/cases.json" ]]; then
      echo "Strict equality failed and no snapshot cases exist at $snapshots/cases.json." >&2
      exit 1
    fi
    node .github/scripts/bicep-migration/snapshot-arm-equivalence.cjs \
      "$output_dir/azuredeploy.json" "$output_dir/compiled.json" "$snapshots/cases.json" "$bicep"
  fi
  count=$((count + 1))
done <<< "$samples"

printf '\nValidated %s conversions against %s %s.\n' "$count" "$source_mode" "$original_source"
