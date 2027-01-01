# Test strategy

Every check has one owner: **put it in the lowest kind of test that can check it.** The lower a test sits, the faster it runs and the less it breaks
for reasons that are not the change, so a case belongs in a unit test, a screen's reaction in an integration test, and only the journey a user
follows from start to finish in Maestro. A suite that is fast enough is a suite that gets run.

## The kinds of test

| Kind | What it is for | Example in this project | Where | Today |
|---|---|---|---|---|
| **Pure unit tests** | Many input/output variations of small pieces of code: rules, parsing, formatting, the logic of a processor (Kide `test { dispatch; expectSideEffect }`), repositories on an in-memory database | `OdometerEntryTest` (every key sequence of the odometer field), `LogDistanceRulesTest` (an equal count, a future moment), `AddVehicleProcessorTest` | `shared/src/commonTest`, `kotlin.test`; JVM-only ones (SQLDelight driver) in `shared/src/androidHostTest` | **Yes** |
| **Compose integration tests** | MVI: a screen together with its processor, the intents a user causes and the state and effects that follow (a field shows its error, a choice survives recreation) | none yet | `shared/src/androidHostTest` (Robolectric with Compose UI test) | **Not yet adopted** (`add-compose-integration-tests`) |
| **Screenshot tests** (Roborazzi) | The structure of the UI changes only intentionally: a reference image per screen state, a diff fails the build | none yet | `shared/src/androidHostTest` (Roborazzi on Robolectric) | **Not yet adopted** (`add-screenshot-tests`) |
| **Maestro flows** | The happy path of a feature, end to end, on a real emulator or device with the real app: what the user does from opening the screen to seeing the result | `vehicles/add-and-browse`, `picture/add` | `maestro/` | **Yes** |

**Unit tests use `kotlin.test`**, not JUnit Jupiter: the shared tests run on every platform (the Android host and iOS), and Jupiter is JVM-only. It is not used in the shared source sets.

### Platform split

- Pure unit tests are **shared**: they live in `commonTest` and run on Android and on iOS, so business logic is checked once for both.
- Robolectric, Compose UI test and Roborazzi are **Android/JVM tools**. Tests that use them are Android tests, never `commonTest`. Because the screens and processors are in `shared`, and `shared` already has an
  `androidHostTest` source set, they live in `shared/src/androidHostTest` and reach the shared screens directly. `androidApp` holds only tests of the shell (the activity, the DI graph), if there are any.
- iOS has no counterpart of these tiers yet: its screens are covered by the shared unit tests, and by a tier of its own once an Xcode project exists. Maestro flows are Android flows today.
- The tiers marked "not yet adopted" above are described here as the target. Their dependencies and first tests are added by their own changes; until then a screen's behavior is checked through its
  processor's unit tests, and what only a rendered screen shows (a control that is reachable, a rotation that keeps what was typed) is checked by a Maestro flow. That is a known gap, not a licence to write
  case-by-case flows.

## Maestro flows are happy paths

A flow follows **one journey** of a feature and checks that it works: add a vehicle in each unit, see it in the list, open its details. It does not check cases, error messages or combinations of inputs.
Several flows per feature are fine; two flows that follow the same journey are not (merge them).

- A case idea ("saving without a name is refused", "a future date is refused") is a unit test of the rule or of the processor. Before an assertion is taken out of a flow, the test that owns it exists and passes.
- What only a flow can show may stay: that the app works with the network off and after being closed and reopened, that a screen survives a rotation, the system's photo chooser and the camera app.
- Flows read the screen the way the user does: text, and the test tags of the app's own screens (`id:`). System dialogs and other apps' windows have no tags and are driven by text.
- **Maestro's `launchApp` grants every permission the app declares**, which a fresh install never has. So every `launchApp` step starts the app
  with all of them unset (`permissions: { all: unset }`), and a flow that reaches a function needing a permission, whether the app's own (the
  live scanner) or another app opened as this one (a camera app chosen in the photo chooser), goes through the system prompt, as a user does.
  A permission the platform starts to require, or one a new function needs, then fails a flow instead of passing unnoticed. A flow that needs
  one allowed for a reason unrelated to what it checks says so after `all: unset` (`camera: allow`); one that checks a revoked grant says
  `camera: deny`. `maestro/check-launch-permissions.sh` (run first by `run.sh`) fails on a `launchApp` without `all: unset`. Lesson of #29:
  once the app declared CAMERA, the camera app could not open from the chooser until CAMERA was granted. Every flow passed, because
  `launchApp` had granted it.

### Manifests and setup

Flows are grouped by feature into **manifests**: Maestro configuration files in `maestro/manifests/<area>.yaml` that list the flows of an area and their order (`flowsOrder`). The flows themselves are in `maestro/<area>/`,
shared steps in `maestro/subflows/`, test photos in `maestro/assets/` (see its README).

A manifest whose flows choose photos starts with `setup.yaml`, which uploads them to the device **once for the whole manifest**; the flows after it do not upload anything (`grep -rn addMedia maestro` lists only setup flows).
A fresh emulator with the debug app installed is all a manifest needs.

```
maestro/run.sh vehicles                # one manifest
maestro/run.sh vehicles distance       # several
maestro/run.sh vehicles edit           # the manifest's setup, then one flow of it
maestro/run.sh --all                   # every plain manifest
maestro/run.sh picture theme clock     # the device-state groups (they change or inspect device state over adb)
```

`run.sh` first removes the test photos earlier runs left on the emulator (each upload adds another copy, and after a few dozen the emulator's `addMedia` starts to fail): see `maestro/reset-media.sh`.
The manifests are Maestro configuration files over the one `maestro/` workspace (Maestro allows media only from inside the workspace), and tags are not used, since Maestro cannot combine them with `flowsOrder`.

`run.sh` also enables the device's "Show taps" setting once per invocation, before the first manifest's flows (not restored afterward), so a failing flow's recording shows exactly where each tap landed.
Without `adb` it skips both this and the photo cleanup, says so, and runs the flows anyway.

A flow whose subject is how already-stored data renders (not the UI path that builds it) may instead start from a
fixture database seeded directly onto the device, rather than building that state through the UI — see
[`docs/test-fixtures.md`](test-fixtures.md), including how a fixture is kept in sync with the schema. A flow may
likewise declare its starting *auth* state — signed out, or signed in as a specific test account — as a `launchApp`
argument (`testingStartUser: "none" | "A" | "B"`, read only by the `fake` flavor's `AuthRepository`), instead of
building it through the sign-in UI, for the same reason and in the same place: every other flow declares nothing
and gets today's default (already signed in), the same way a flow with no fixture argument gets an empty database
and builds whatever it needs through the UI (`add-firebase-auth`).

## What is run when

| When | What |
|---|---|
| While working on a change | The unit tests that concern the code (`./gradlew :shared:allTests` when in doubt), and **the manifests of the functionality the change touches** (a change to the vehicle picture runs `picture`; one to the add and edit forms runs `vehicles`, and so on). Only flows that were changed, or that exercise the screens changed. |
| The final regression run of a change (before `/openspec-archive-change`) | `./gradlew :shared:allTests :androidApp:assembleDebug codeQuality` and `scripts/validate-specs.sh` (see [Spec validation](#spec-validation)). `codeQuality` is the static analysis gate (ktlint, detekt, Android lint; see [`docs/code-quality.md`](code-quality.md)). **Maestro is not part of it.** |
| A major refactoring (navigation, storage or theme across every screen, the build, the Maestro suite itself) | Everything, including `maestro/run.sh --all` and the device-state groups. The developer says when a change is a major refactoring; it is not decided by the change's author. |

A change's tasks therefore name the manifests to run, and do not ask for the whole suite unless the change is a major refactoring.

## Spec validation

`scripts/validate-specs.sh` is the spec validation, in the final regression run and in CI's `spec-validation` job
(which first runs the repository scripts' own tests, `node --test 'scripts/*.test.mjs'`). It runs
`openspec validate --all --strict`: every main spec and every active change, where any error or warning fails, a
requirement over 500 characters or an unknown `.openspec.yaml` key included.

OpenSpec length-checks a change's ADDED requirements and the main specs, but not a MODIFIED requirement in a change
that is not archived yet. A change that makes a requirement too long therefore passes until its archive commit, and
fails there: the archive is the last commit of its pull request, so the pull request can't merge with it. When a
change rewords a requirement, keep it at 500 characters or fewer; split it into requirements that each state one
behavior when it would grow past that.

Issue #13 split the long requirements the main specs had when OpenSpec 1.14 added the warning (76 of them), in four
batches (`split-long-requirements-a` to `-d`). Until the last, a ratchet (`ratchet-spec-validation`) kept them from
growing.

