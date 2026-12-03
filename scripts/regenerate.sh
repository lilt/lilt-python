#!/usr/bin/env bash
# Regenerate the client in place from an OpenAPI spec.
#
#   scripts/regenerate.sh <spec-file> <new-version>
#
# Uses the generator version recorded in .openapi-generator/VERSION, run through
# the pinned Docker image openapitools/openapi-generator-cli:v<version>, with the
# options in openapi-generator-config.yaml and the template override in
# templates/. Files listed in .openapi-generator-ignore are not touched.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "usage: $0 <spec-file> <new-version>" >&2
  exit 2
fi

spec=$1
version=$2
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"

if [ ! -f "$spec" ]; then
  echo "spec file not found: $spec" >&2
  exit 2
fi
if ! [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "version must look like 1.2.3 (no 'v' prefix): $version" >&2
  exit 2
fi
case "$spec" in
  /*) case "$spec" in "$root"/*) spec=${spec#"$root"/} ;; *) echo "spec must be inside the repository: $spec" >&2; exit 2 ;; esac ;;
esac

generator_version=$(tr -d '[:space:]' < .openapi-generator/VERSION)
image="openapitools/openapi-generator-cli:v${generator_version}"

# Generated output is written as the calling user, not root.
docker run --rm \
  --user "$(id -u):$(id -g)" \
  -v "$root":/local -w /local \
  "$image" generate \
  -c openapi-generator-config.yaml \
  -i "$spec" \
  -p "packageVersion=${version}"

# The generator stamps its own version into README.md; keep the VERSION file in
# step so it never lies about how the code was produced.
printf '%s' "$generator_version" > .openapi-generator/VERSION
