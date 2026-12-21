# ECCPlatformIOS

**Requires Xcode 26 or newer (the framework is built with the iOS 26 SDK; older Xcode fails at link time with a missing UIViewLayoutRegion symbol).**

Swift package that ships the compiled ECC platform for iOS, one binary per flavor (marketplace, ottito, flicks, icare).
Brand values (API URL, client id, Razorpay key, optional `legalBaseUrl`) are not inside the binary: the app reads `brand.json` from its own bundle.

Most customers do **not** need to build anything. Add this package in Xcode (or use the `ECCBrandIOS` template, which already does)
and pick the product for your flavor: it downloads our prebuilt release XCFramework through SwiftPM.

## Versions and tags (what a customer pins)

The version is the **ECC platform version of your flavor**, the same number your ECCBrands kit records in
`template-apps/<flavor>Template/index.json` under `latestVersions` (for example `ecc-platform-iosarm64-ottito`: `1.0.81`).
Flavors can sit on different platform versions (flicks and icare may lag), so versions are per flavor:

- Release and git tag: `v<platform version>-<flavor>`, for example `v1.0.81-ottito`. The release holds `ComposeApp-<flavor>.xcframework.zip`.
- SwiftPM version: the same tag read as semver, `1.0.81-ottito` (SwiftPM accepts a leading `v` and a pre-release suffix).
  A customer pins it **exactly**: `.package(url: "https://github.com/Indroids/ECCPlatformIOS", exact: "1.0.81-ottito")` and uses the product `ECCPlatformOttito`.
  (Exact only: SwiftPM treats a `-flavor` suffix as a pre-release, so ranges such as `from:` do not select it.)
- SwiftPM reads `Package.swift` at that tag. The publish step commits the new pin (`pins.txt`, `Package.swift`) to a `pin/<flavor>-<version>`
  branch and creates the release with `--target` set to that commit, so the tag always contains the matching url and checksum.
  Then it opens a PR so the default branch records the pin too.
- Why per-flavor tags and not one repo-wide `<version>` tag: one tag would need every flavor built at the same version, which the platform does not guarantee.

Checked locally: a package with tags `v1.0.81-ottito` and `v1.0.80-flicks`, depended on with `exact: "1.0.81-ottito"`, resolves to that tag with `swift package resolve`.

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
