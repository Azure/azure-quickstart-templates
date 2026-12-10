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

exec node .github/scripts/bicep-migration/validate-bicep-conversions.cjs "$bicep" "$source_mode" "$original_source"
