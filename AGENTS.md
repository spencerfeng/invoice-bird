# Project: Invoice Bird

## Quick Reference
- **Platform**: iOS 27+
- **Language**: Swift 6.4
- **UI Framework**: SwiftUI
- **Architecture**: MVVM with @Observable
- **Minimum Deployment**: iOS 27.0
- **Package Manager**: Swift Package Manager
- **Data and purchases**: SwiftData (CloudKit-compatible from day one), StoreKit 2
- **Device and language**: iPhone only, portrait on iPhone, English only. The iPhone Duo's inner screen ignores the portrait lock and gets the regular width size class, so lay out by size class, not orientation
- **Tests**: Swift Testing, test-first for every InvoiceKit task

## Build plan
- The plan is docs/BUILD_PLAN.md. Read it before starting work and follow it phase by phase.
- Keep it up to date when plans change, and tick tasks off when done.
- Work on main. No feature branches, PRs or UI tests. Shipping uses Xcode Cloud: see `docs/RELEASE_PROCESS.md`. Release branches (`release/*`) and tags (`v*`) exist only for that process.
- Never commit or push until Spencer explicitly says so. When work is done, show what changed and suggest a commit message, then wait. Approval covers that one commit only.

## Project Generation (XcodeGen)
This project uses XcodeGen. `project.yml` is the source of truth for the Xcode project, Info keys, entitlements, and the shared scheme. Generated files are gitignored — never edit them.

XcodeGen writes `project.pbxproj`, `InvoiceBird/Info.plist`, `InvoiceBird/InvoiceBird.entitlements`, the shared scheme, and the inner workspace stub. The Swift package lockfile under `InvoiceBird.xcodeproj/` stays committed.

- **Add a new file**: place the `.swift` file in the correct directory under `InvoiceBird/` or `InvoiceBirdTests/`, then run `xcodegen generate`
- **Regenerate after pulling**: run `xcodegen generate` if the project fails to open or build after a pull that changed `project.yml`
- **Info keys**: put nested or custom keys in `info.properties` (App Transport Security, fonts, background modes, and the version keys below). Put keys Xcode actually merges from build settings in `INFOPLIST_KEY_*`. Do not put `MARKETING_VERSION` or `CURRENT_PROJECT_VERSION` values in `project.yml`: they live in `Configuration/Base.xcconfig`, where CI writes `MARKETING_VERSION`. Because XcodeGen writes an explicit `Info.plist`, `info.properties` must map `CFBundleShortVersionString` to `$(MARKETING_VERSION)` and `CFBundleVersion` to `$(CURRENT_PROJECT_VERSION)`; otherwise the plist hard-codes 1.0 and CI's version is ignored. `ProjectConfigurationTests` checks this.
- **Target settings win**: XcodeGen's platform presets set some build settings on each target (iOS sets `TARGETED_DEVICE_FAMILY: '1,2'`), which override the project-level `settings`. Put such a setting on the target, as the app's iPhone-only `TARGETED_DEVICE_FAMILY: "1"` is; `ProjectConfigurationTests` checks it.

## Localized strings

The app is English only, but user-facing text still goes through localized APIs (`Text("…")`,
`String(localized:)`) so it can be translated later.

The app target sets `SWIFT_EMIT_LOC_STRINGS: YES` in `project.yml`. **Do not remove it.** Xcode's app
template sets it; XcodeGen does not. Without it the compiler emits no `.stringsdata`, so a string catalog
would see no extracted keys and silently mark every string stale. `ProjectConfigurationTests` fails if the
setting goes.

There are two catalogs: the app's (`InvoiceBird/Resources/Localizable.xcstrings`) and the InvoiceKit
package's (`InvoiceKit/Sources/InvoiceKit/Resources/Localizable.xcstrings`), for the wording the package returns
(the tax step, rate errors, tax ID and not-registered labels, the PDF's title, colour names). In InvoiceKit write
`String(localized: "…", bundle: .module, comment: "…")`; without `bundle: .module` the lookup goes to the app's
catalog. `LocalizationCatalogTests` fails when a key used in either target's source is missing from its catalog
or marked stale. Then:

- Store each catalog as Xcode writes it (Xcode's key order, no trailing newline). The pre-commit hook runs
  `Scripts/normalize-string-catalog.swift` on each staged catalog, so a reorder-only diff is expected and
  should be reviewed by keys and values, not line order.
- Xcode updates the catalogs on IDE builds only. After a CLI-only change, sync one by hand with
  `xcstringstool sync <catalog> --stringsdata <file>…`, passing that target's `.stringsdata` files from the
  build's `Intermediates.noindex` (`InvoiceBird.build/…/InvoiceBird.build` for the app,
  `InvoiceKit.build/…/InvoiceKit-t.build` for the package), then normalize it with
  `swift Scripts/normalize-string-catalog.swift <catalog>`. The file passed must be named `Localizable.xcstrings`.
- Write plurals by hand in the catalog (`variations.plural` with `one` and `other`).

## Copy

- Never imply the app knows or checks tax rates: no rate appears as an example or default ("Check with your tax
  office or accountant"). Never imply payments are tracked automatically: the user marks an invoice paid.
- Capitalisation follows Apple's title style for screen titles, buttons (including menu, alert and swipe actions,
  but not a picker's choices) and alert titles that aren't sentences: "New Invoice", "Mark as Sent", "New Invoice for This Client",
  "Couldn't Send". Lowercase articles, coordinating conjunctions and short prepositions (a, the, and, or, for, to,
  as, in, on, from) unless first or last. Everything else is sentence case: section captions, row and field labels,
  prompts, empty states, status lines, alert titles that are sentences, and accessibility labels.
- Write the Settings path with ›: "Settings › Tax". In sentences give examples with "like"; "e.g." only in short
  prompts and brackets.

## XcodeBuildMCP Integration
**IMPORTANT**: This project uses XcodeBuildMCP for all Xcode operations.
- Build: `mcp__xcodebuildmcp__build_sim` (or `build_run_sim` to launch it)
- Test: `mcp__xcodebuildmcp__test_sim`
- Clean: `mcp__xcodebuildmcp__clean`
- Simulator: `iPhone 18 Pro` on iOS 27.0. The older iOS 26.5 simulators can't run the app.

**Always pass `-collect-test-diagnostics never` when running tests** — as an extra argument to the
XcodeBuildMCP test tool, or directly on `xcodebuild test`. By default `xcodebuild` collects simulator
diagnostics (`simctl diagnose`) whenever a test fails, and with Xcode 27.1 that step intermittently stalls
until its 600-second timeout, so a failing run takes ten minutes to report. Passing runs are unaffected.

## Running on a device

Xcode must be signed in to the developer account (Xcode › Settings › Accounts, team 6XHT3APZP2), the iPhone
unlocked, and on a cable or the same Wi-Fi. From the command line:

```bash
xcrun devicectl list devices    # the iPhone's identifier
xcodebuild -project InvoiceBird.xcodeproj -scheme InvoiceBird -configuration Debug \
  -destination 'id=<device id>' -derivedDataPath /tmp/dd-device -allowProvisioningUpdates build
xcrun devicectl device install app --device <device id> "/tmp/dd-device/Build/Products/Debug-iphoneos/Invoice Bird.app"
xcrun devicectl device process launch --device <device id> --console --terminate-existing \
  com.spencerfeng.invoicebird.dev -- -DebugPremium YES
```

A Debug build is **Dev Invoice Bird** (`com.spencerfeng.invoicebird.dev`), so it installs beside the App Store
app; Release is Invoice Bird (`com.spencerfeng.invoicebird`). Both use the same iCloud container, but a Debug
build talks to CloudKit's development environment, so their data stays apart. Buying Premium in Dev Invoice Bird
on a device can't reach the App Store's product (it belongs to the App Store app's id); use `-DebugPremium YES`.

Put `--` before the app's own arguments, or `devicectl` reads them as its own and never launches the app.
`-DebugPremium YES` makes a Debug build Premium for that launch only (opening the app from the Home
Screen drops it), so iCloud sync is on while Settings' switch is on and the iPhone is signed in to
iCloud. A Debug build's `SyncEventLog` prints each sync event ("iCloud sync: setup succeeded",
"… export failed: …"). Command-line signing turns on iCloud for the app ID; a
newly created container can answer "Bad Container" for a few minutes until Apple's servers have it.

## Project Structure

Business logic (money, tax, status, numbering, the free limit) lives in the local `InvoiceKit` Swift package
with no UI imports. Test it on the Mac with `cd InvoiceKit && swift test`; the `InvoiceBird` scheme's test
action runs its tests too. The bundle ID is `com.spencerfeng.invoicebird` (Debug builds:
`com.spencerfeng.invoicebird.dev`) and the iCloud container is `iCloud.com.spencerfeng.invoicebird`.

```
InvoiceKit/                 # Local Swift package: pure logic, Sources/ and Tests/
InvoiceBird/
├── App/                    # App entry point, App delegate
├── Features/               # Feature modules
│   ├── [FeatureName]/
│   │   ├── Views/          # SwiftUI views
│   │   ├── ViewModels/     # @Observable classes
│   │   └── Models/         # Data models
├── Core/                   # Shared utilities
│   ├── Extensions/
│   ├── Services/
│   └── Networking/
├── Resources/              # Assets, Localizations
└── Tests/
```

## Testing Requirements
- Comprehensive unit tests for all ViewModels
- Use Swift Testing framework (`@Test`, `#expect`)
- Test-first for InvoiceKit: write the failing test, then the code
- No UI tests, and none are to be added — there is no UI test target and `NoUITestsTests` fails if one appears
- Minimum 95% code coverage for business logic (InvoiceKit). The scheme gathers coverage for the app and
  InvoiceKit; check it with `mcp__xcodebuildmcp__get_coverage_report`
- Screens are checked with SwiftUI previews in light and dark

## SwiftUI Previews

Give every screen a `#Preview`, and check it in light and dark.

Give previews sample data with `.modelContainer(AppModelContainer.preview)`: an in-memory store (never synced)
matching the design boards, with an Australian business, five clients and an invoice in every status. It lives in
`Core/Models/AppModelContainer+Preview.swift` and is compiled in Debug only, so
**wrap every `#Preview` that uses it in `#if DEBUG … #endif`.** Release builds compile `#Preview` blocks too, so
an unwrapped one fails the Release build. Check with:

```bash
xcodebuild -project InvoiceBird.xcodeproj -scheme InvoiceBird -configuration Release \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

## Comments

- Comment only what the code can't say: why it works this way, a decision made with Spencer (with its date), the
  design board or DESIGN.md section it follows, or a trap. Don't restate what the code does.
- Keep each comment short: one or two lines, no repeated detail from DESIGN.md.
- Don't quote on-screen wording; name the screen or action by its role ("the send button", "the tax settings
  screen"). The strings live in the code and the catalogs, and quoted copy goes stale when wording changes.

## Code Style (SwiftFormat + SwiftLint)

Install via Homebrew: `brew install swiftformat swiftlint`

Config: `.swiftformat` and `.swiftlint.yml` at the repo root. Applies to `InvoiceBird/`, `InvoiceBirdTests/` and `InvoiceKit/`.

**Before committing Swift changes**, format then lint:

```bash
swiftformat InvoiceBird InvoiceBirdTests InvoiceKit
swiftlint
```

Useful variants:

- Check formatting without writing: `swiftformat InvoiceBird InvoiceBirdTests InvoiceKit --lint` (the `--lint` flag must follow the paths)
- SwiftLint auto-fix (safe fixes only): `swiftlint --fix`
- Fail on warnings: `swiftlint --strict` (also enabled in `.swiftlint.yml`)

**Git pre-commit hook** (normalizes the string catalog, once there is one, when it is staged; formats and lints staged `.swift`
files under `InvoiceBird/`, `InvoiceBirdTests/` and `InvoiceKit/`, skipping those steps when none are staged):

```bash
./Scripts/install-git-hooks.sh   # once per clone
```

See `README.md` for full usage details.

## Git Commits

Use [Conventional Commits](https://www.conventionalcommits.org/) for **all** git commits in this repo.

Format:

```
type(optional-scope): short imperative summary
```

Common types: `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `build`, `ci`, `chore`.

Examples:

```
feat(editor): add line item quantity field
fix(tax): round inclusive tax per line
chore: update SwiftLint configuration
```

## Issue tracker

Issues live in GitHub Issues for this repo (use the `gh` CLI).
