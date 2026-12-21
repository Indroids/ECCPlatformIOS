#!/usr/bin/env bash
# Checks that this machine can link one flavor's XCFramework, before any build starts.
#   scripts/check-runner.sh [--heap <gradle heap, e.g. 12g>]
# Fails (exit 1) when RAM < 16 GB; warns when free disk < 40 GB or Xcode < 26.
# Test overrides (no real machine needed): ECC_TEST_MEMSIZE_BYTES, ECC_TEST_DISK_FREE_GB, ECC_TEST_CPU_COUNT, ECC_TEST_XCODE_VERSION.
set -euo pipefail

heap="12g"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --heap) heap="$2"; shift 2 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

min_ram_gb=16
min_disk_gb=40
min_xcode_major=26

mem_bytes="${ECC_TEST_MEMSIZE_BYTES:-$(sysctl -n hw.memsize)}"
ram_gb=$(( mem_bytes / 1073741824 ))
disk_gb="${ECC_TEST_DISK_FREE_GB:-$(df -g / | awk 'NR==2 {print $4}')}"
cpus="${ECC_TEST_CPU_COUNT:-$(sysctl -n hw.ncpu)}"
xcode_version="${ECC_TEST_XCODE_VERSION:-$(xcodebuild -version | awk 'NR==1 {print $2}')}"
xcode_major="${xcode_version%%.*}"

summary="${GITHUB_STEP_SUMMARY:-/dev/null}"
errors=""
warnings=""

emit() { # level, text: a GitHub annotation plus plain text for local runs
  while IFS= read -r line; do echo "::$1::$line"; done <<<"$2"
}

if (( ram_gb < min_ram_gb )); then
  errors="This runner has ${ram_gb} GB of RAM, but linking one flavor's XCFramework needs at least ${min_ram_gb} GB.
Why it matters: the Kotlin/Native link runs inside the Gradle JVM and needed about 14 GB of heap in our measurements (about 11.5 minutes on a 16 GB Apple silicon Mac). A standard GitHub-hosted macOS runner has about 7 GB, so the build would be killed with an out-of-memory error part way through.
How to fix it, in this order:
1. Run this workflow in YOUR OWN fork or organisation, on a runner you control, and pass its label in the 'runner' input. Either a GitHub larger macOS runner you provisioned (https://docs.github.com/en/actions/using-github-hosted-runners/using-larger-runners) or a self-hosted runner on your own Mac with at least ${min_ram_gb} GB of RAM (https://docs.github.com/en/actions/hosting-your-own-runners). A self-hosted label looks like: self-hosted,macOS,ARM64 (enter the single label your runner uses).
2. Or skip building entirely: use our prebuilt release XCFramework. It is already listed as a product in this repository's Package.swift, so add the package in Xcode and pick the product for your flavor.
3. Heap setting: the JVM heap comes from the 'gradleHeap' input (now ${heap}; default 12g). Lower values may run out of memory during the link, higher values need more RAM than the runner has. Change it only on a runner with enough free memory, for example 14g on a 24 GB machine."
fi

if (( disk_gb < min_disk_gb )); then
  warnings="Only ${disk_gb} GB of disk is free; ${min_disk_gb} GB or more is recommended (Gradle caches, Kotlin/Native toolchain and the XCFramework slices). The build may fail with 'No space left on device'. Free space or use a runner with a larger disk."
fi

if (( xcode_major < min_xcode_major )); then
  warnings="${warnings:+$warnings
}Xcode ${xcode_version} found; Xcode ${min_xcode_major} or newer is recommended. The Kotlin/Native iOS targets may fail to link against an older SDK. Select a newer Xcode on the runner (xcode-select) or use a runner image that has it."
fi

{
  echo "### Runner check"
  echo "| Measured | Value | Needed |"
  echo "|---|---|---|"
  echo "| RAM | ${ram_gb} GB | >= ${min_ram_gb} GB |"
  echo "| Free disk | ${disk_gb} GB | >= ${min_disk_gb} GB (recommended) |"
  echo "| CPUs | ${cpus} | more is faster |"
  echo "| Xcode | ${xcode_version} | >= ${min_xcode_major} (recommended) |"
  echo "| Gradle heap | ${heap} | set by the 'gradleHeap' input |"
} >> "$summary"
echo "Runner: ${ram_gb} GB RAM, ${disk_gb} GB free disk, ${cpus} CPUs, Xcode ${xcode_version}, Gradle heap ${heap}"

if [[ -n "$warnings" ]]; then
  emit warning "$warnings"
  { echo; echo "**Warning**"; echo; echo "$warnings"; } >> "$summary"
fi
if [[ -n "$errors" ]]; then
  emit error "This runner cannot link the framework. $errors"
  { echo; echo "**This runner cannot link the framework**"; echo; echo "$errors"; } >> "$summary"
  exit 1
fi
echo "Runner check passed."
