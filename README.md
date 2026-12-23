# Invoice Bird

An iPhone app for making and sending invoices. iOS 27+, SwiftUI, SwiftData, Swift Testing.

## Getting started

```bash
brew install xcodegen swiftformat swiftlint
./Scripts/install-git-hooks.sh   # once per clone
xcodegen generate                # after cloning, and whenever project.yml changes
open InvoiceBird.xcodeproj
```

`project.yml` is the source of truth for the Xcode project; the generated project, `Info.plist` and
entitlements are gitignored.

## Layout

- `InvoiceBird/` – the app (SwiftUI, MVVM with `@Observable`).
- `InvoiceBirdTests/` – app unit tests.
- `InvoiceKit/` – a local Swift package with all money, tax, status, numbering and free-limit logic. No UI imports.
- `docs/DESIGN.md` – how every screen looks and behaves.

## Testing

```bash
# Fast: InvoiceKit on the Mac
cd InvoiceKit && swift test

# Everything: app tests plus InvoiceKit, in the simulator
xcodebuild -project InvoiceBird.xcodeproj -scheme InvoiceBird \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  test -collect-test-diagnostics never
```

There are no UI tests; screens are checked with SwiftUI previews in light and dark.

## Code style

```bash
swiftformat InvoiceBird InvoiceBirdTests InvoiceKit
swiftlint
```

The pre-commit hook runs both on staged Swift files.

## Release

Shipping uses Xcode Cloud: a `release/1.0.0` branch builds TestFlight, and a `v1.0.0` tag seals the App Store archive. See `docs/RELEASE_PROCESS.md`. Day-to-day work stays on `main`.

## Conventions

See `AGENTS.md` for project conventions, and use Conventional Commits.
Work happens on `main` with no feature branches or pull requests. Agents never commit or push until Spencer says so.
