#!/usr/bin/env bash
# Prints the platform library version to build for a flavor.
#   scripts/resolve-version.sh <flavor> [<version>]
# A given version is used as is. Blank = the newest release in
# https://bundle.indroids.in/releases/com/ind/eccsdui/ecc-platform-<flavor>/maven-metadata.xml (the <release> element).
# Versions differ per flavor (marketplace and ottito are newest; flicks and icare can lag), so the lookup is per flavor.
# Test override: ECC_TEST_METADATA_FILE=<xml file> reads that file instead of the network.
set -euo pipefail

flavor="${1:?usage: resolve-version.sh <flavor> [<version>]}"
requested="${2:-}"
base="https://bundle.indroids.in/releases/com/ind/eccsdui/ecc-platform-${flavor}"

if [[ -n "$requested" ]]; then
  echo "$requested"
  exit 0
fi

if [[ -n "${ECC_TEST_METADATA_FILE:-}" ]]; then
  xml="$(cat "$ECC_TEST_METADATA_FILE")"
else
  xml="$(curl -fsSL --retry 3 --max-time 30 "$base/maven-metadata.xml")" || {
    echo "::error::Could not read the release list for flavor '${flavor}' from ${base}/maven-metadata.xml. Check your network, or enter the 'version' input yourself (for example 1.0.84)." >&2
    exit 1
  }
fi

version="$(sed -n 's:.*<release>\(.*\)</release>.*:\1:p' <<<"$xml" | head -1)"
if [[ -z "$version" ]]; then
  echo "::error::Flavor '${flavor}' has no <release> in ${base}/maven-metadata.xml, so there is no published release to build. Ask ECC which version your kit covers and enter it in the 'version' input." >&2
  exit 1
fi
echo "$version"
