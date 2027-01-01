# Driving Log

Kotlin Multiplatform app for tracking trips and mileage, developed spec-first with OpenSpec.

## Prerequisites

- JDK 17+ (21 recommended)
- Android SDK (set `sdk.dir` in `local.properties`)
- Xcode on macOS for iOS builds
- Node.js 22.20+ and OpenSpec: `npm install -g @fission-ai/openspec@2.5.0`, the version CI validates with

## Getting started with OpenSpec

```sh
openspec init          # choose Claude Code; adds its skills, keeps openspec/config.yaml
openspec list --specs
```

Then in Claude Code: `/openspec-propose <first-feature>`, review, `/openspec-apply-change`, `/openspec-archive-change`.

## Build

```sh
./gradlew :shared:allTests
./gradlew :androidApp:assembleDebug
```

## Distributing a build to testers

See `docs/distribution.md`.

## License

Driving Log is licensed under the [Apache License 2.0](LICENSE). See [`NOTICE`](NOTICE) for the copyright notice and
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for the third-party material in this repository and its licenses.

Contributions are accepted only under the same license. Under section 5 of the license, anything you submit for
inclusion is licensed under the Apache License 2.0 unless you explicitly state otherwise; a submission offered under
other terms, or marked "Not a Contribution", is not accepted. There is no contributor agreement to sign and no
sign-off line to add.
