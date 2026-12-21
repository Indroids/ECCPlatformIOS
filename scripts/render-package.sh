#!/usr/bin/env bash
# Renders Package.swift from Package.swift.template with one library product + binaryTarget per pinned flavor.
#   render-package.sh --out Package.swift --pin ottito=<tag>:<checksum> [--pins-file pins.txt]
#   render-package.sh --out Package.swift --local ottito=<path to ComposeApp.xcframework>   (local verification only)
# Release asset name: ComposeApp-<flavor>.xcframework.zip under tag v<version>-<flavor>.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
out=""
pinsfile=""
declare -a entries=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --out) out="$2"; shift 2 ;;
    --pin) entries+=("pin|$2"); shift 2 ;;
    --local) entries+=("local|$2"); shift 2 ;;
    --pins-file) pinsfile="$2"; shift 2 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done
if [[ -n "$pinsfile" ]]; then   # lines: <flavor> <tag> <checksum>; '#' comments allowed
  while read -r f t c; do [[ -z "${f:-}" || "$f" == \#* ]] || entries+=("pin|$f=$t:$c"); done < "$pinsfile"
fi
[[ -n "$out" ]] || { echo "--out is required" >&2; exit 2; }
[[ ${#entries[@]} -gt 0 ]] || { echo "at least one --pin or --local is required" >&2; exit 2; }

capitalize() { local s="$1"; echo "$(tr '[:lower:]' '[:upper:]' <<<"${s:0:1}")${s:1}"; }
products=""
targets=""
for entry in "${entries[@]}"; do
  kind="${entry%%|*}"; rest="${entry#*|}"; flavor="${rest%%=*}"; value="${rest#*=}"
  case "$flavor" in marketplace|ottito|flicks|icare) ;; *) echo "unknown flavor: $flavor" >&2; exit 2 ;; esac
  name="ECCPlatform$(capitalize "$flavor")"
  products+="        .library(name: \"$name\", targets: [\"$name\"]),"$'\n'
  if [[ "$kind" == "pin" ]]; then
    tag="${value%%:*}"; checksum="${value#*:}"
    [[ "$checksum" =~ ^[0-9a-f]{64}$ ]] || { echo "bad checksum for $flavor: $checksum" >&2; exit 2; }
    targets+="        .binaryTarget(name: \"$name\", url: \"https://github.com/Indroids/ECCPlatformIOS/releases/download/$tag/ComposeApp-$flavor.xcframework.zip\", checksum: \"$checksum\"),"$'\n'
  else
    targets+="        .binaryTarget(name: \"$name\", path: \"$value\"),"$'\n'
  fi
done

while IFS= read -r line; do
  case "$line" in
    "//@PRODUCTS@") printf '%s' "$products" ;;
    "//@TARGETS@") printf '%s' "$targets" ;;
    *) printf '%s\n' "$line" ;;
  esac
done < "$root/Package.swift.template" > "$out"
