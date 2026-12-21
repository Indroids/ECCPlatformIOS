# ECCPlatformIOS

Swift package that ships the compiled ECC platform for iOS, one binary per flavor (marketplace, ottito, flicks, icare).
Brand values (API URL, client id, Razorpay key, optional `legalBaseUrl`) are not inside the binary: the app reads `brand.json` from its own bundle.

Most customers do **not** need to build anything. Add this package in Xcode (or use the `ECCBrandIOS` template, which already does)
and pick the product for your flavor: it downloads our prebuilt release XCFramework through SwiftPM.

## Build the XCFramework yourself

Only if you want your own binary. The workflow `Build XCFramework (manual)` (Actions > Run workflow) builds one flavor from the
published ECC platform libraries (`https://bundle.indroids.in/releases`, anonymous read, no secrets).

**Use a runner you control.** Linking one flavor runs in the Gradle JVM and needs about 14 GB of heap. A standard GitHub-hosted
macOS runner has about 7 GB of RAM and will be killed, and we do not provide a runner for you. Run the workflow in your own fork or
organisation and pass the runner in the `runner` input:

- a GitHub larger macOS runner you provisioned (https://docs.github.com/en/actions/using-github-hosted-runners/using-larger-runners), or
- a self-hosted runner on your own Mac (https://docs.github.com/en/actions/hosting-your-own-runners), for example label `self-hosted`.

| Requirement | Value |
|---|---|
| RAM | at least 16 GB (the check fails below this) |
| Free disk | 40 GB or more recommended (warning below this) |
| Xcode | 26 or newer recommended (warning below this) |
| Duration | about 12 minutes on a 16 GB Apple silicon machine |

Inputs: `flavor` (the one your ECC kit covers), `version` (blank = the newest release of that flavor on Maven; the resolved version
is printed in the run summary; flavors can differ, marketplace and ottito are newest, flicks and icare may lag), `runner` (default
`macos-14`, which is too small for the link), `gradleHeap` (default `12g`), and `publish` (default false: only upload an artifact).

**How a too-small runner fails.** The first step, `scripts/check-runner.sh`, reads RAM, free disk, CPUs and Xcode, and before any build stops with
`::error::` lines (also written to the run summary) that say what it measured, why it matters, and the fixes in order: (1) run it in
your own fork or organisation on a runner with at least 16 GB, passing its label in `runner`; (2) skip building and use the prebuilt
release XCFramework from this package's `Package.swift`; (3) change the JVM heap with `gradleHeap`. You can run the same check locally:
`scripts/check-runner.sh --heap 12g`.

`pins.txt` (`<flavor> <tag> <checksum>`) is written only by `publish=true`, which opens a PR with the new pin; nothing is published otherwise.
