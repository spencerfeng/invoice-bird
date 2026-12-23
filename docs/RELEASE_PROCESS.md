# Release Process

How a version goes from "ready to start QA" to "on the App Store," using Xcode Cloud.

## TL;DR

```bash
# 0. If a stored SwiftData model changed since the last deploy, deploy the CloudKit schema first
#    (see "Before you cut the branch" below)

# 1. Cut a release branch from main
git checkout -b release/1.0.0 main
git push origin release/1.0.0
# -> Xcode Cloud builds 1.0.0 (N) and sends it to the QA TestFlight group

# 2. Fix bugs QA finds directly on the release branch
git commit -m "Fix layout bug on checkout screen"
git push origin release/1.0.0
# -> Xcode Cloud builds 1.0.0 (N+1), then (N+2), etc. — same version, new build each push

# 3. QA approves a build. Tag that exact commit.
git tag v1.0.0
git push origin v1.0.0
# -> Xcode Cloud builds the sealed, production MARKETING_VERSION 1.0.0 archive
#    and uploads it as "TestFlight and App Store"

# 4. Submit that build for App Store review in App Store Connect.
# If Apple rejects it, see "If Apple rejects the submission" below —
# don't do step 5 until the app is actually Approved/Released.

# 5. Merge the release branch back and clean up
git checkout main
git merge release/1.0.0
git push origin main
git branch -d release/1.0.0
```

## How it works

Two Xcode Cloud workflows do the work; `ci_scripts/ci_post_clone.sh` sets the version before either one builds.

| Workflow | Triggers on | Sets `MARKETING_VERSION` from | Produces |
|---|---|---|---|
| **Release QA** | push to `release/*` | branch name (`release/1.0.0` → `1.0.0`) | TestFlight build for QA, auto-incrementing build number |
| **App Store Tag** | push of tag `v*` | tag name (`v1.0.0` → `1.0.0`) | Sealed production archive at the exact commit QA approved |

Both workflows use the same explicit Xcode version so the QA build and the sealed production build always compile with an identical toolchain. `.xcode-version` at the repo root records that version; Xcode Cloud reads it from each workflow's Environment dropdown, which must match the file.

Day-to-day work stays on `main`. Release branches and tags exist only for this shipping process.

### Why a release branch instead of tagging immediately

Every push to `release/1.0.0` produces a new build (`1.0.0 (N)`, `1.0.0 (N+1)`, ...) without needing a new tag or a version bump each time. The Git tag only gets created once, on the commit QA actually signs off on — so `v1.0.0` in Git history always points at what shipped, not at an early attempt that needed fixes.

### Build numbers never reset

Xcode Cloud keeps **one build-number counter per app**, shared by every workflow and every
version. Each build — QA branch pushes, tag builds, reruns, and failed runs that got far enough to
be numbered — takes the next number. So a new version does not start at build 1: if 1.0.0 used
builds 1–14, the first `release/1.1.0` build is `1.1.0 (15)`. `N` in this document means
"whatever the counter is at".

This is expected and harmless. App Store Connect only requires each upload's build number to be
higher than the last, users only ever see the version, and each build number in Xcode Cloud links
back to the commit it built. The counter can be moved forward (but not back) in App Store
Connect → Xcode Cloud → Settings → Build Number; there is no need to.

### Why `ci_post_clone.sh` runs `xcodegen generate`

This project's XcodeGen outputs (project file, Info.plist, entitlements, scheme) are gitignored (see `AGENTS.md`) — they don't exist in a fresh Xcode Cloud checkout. `ci_scripts/ci_post_clone.sh` runs `xcodegen generate` before touching the version, otherwise there's no project to set the version on or archive.

Version-setting doesn't use `agvtool`: XcodeGen writes an explicit `Info.plist` whose `CFBundleShortVersionString` is `$(MARKETING_VERSION)`, so the archive takes the version from that build setting. `ci_post_clone.sh` instead `sed`s `MARKETING_VERSION` directly into `Configuration/Base.xcconfig`, then checks the line was written. Do not put `MARKETING_VERSION` in `project.yml`. The version has three parts (`1.0.0`); a branch or tag that isn't fails the clone script.

## One-time setup (Xcode Cloud)

Skip this section if both workflows already exist.

The App Store Connect record for Invoice Bird (`com.spencerfeng.invoicebird`) has to exist first, and this Mac's Xcode has to be signed in to the developer account. Generate the project locally (`xcodegen generate`) so Xcode can see the `InvoiceBird` scheme, then:

1. Xcode → Report Navigator (⌘9) → Cloud tab → right-click the app → **Manage Workflows...**
2. Create **Release QA**:
   - Start Condition: Branch Changes → Custom Branches → pattern `release/*`
   - Environment: Xcode Version → **27.3** (matches `.xcode-version`)
   - Archive: scheme `InvoiceBird`, Deployment Preparation → TestFlight and App Store
   - Post-Action: TestFlight Internal Testing → QA group
3. Create **App Store Tag**:
   - Start Condition: Tag Changes → pattern `v*`
   - Environment: Xcode Version → **27.3**
   - General: enable **Restrict Editing**
   - Archive: scheme `InvoiceBird`, Deployment Preparation → TestFlight and App Store
   - Post-Action: notify release managers

## Releasing a version, step by step

### Before you cut the branch: deploy CloudKit schema changes

Only needed when a stored SwiftData model has changed since the last deploy. TestFlight and App Store builds use CloudKit's Production environment, which rejects fields it doesn't have, so a record using a new one fails to sync. Pushing the release branch starts the first TestFlight build, so deploy before that. If a fix on the release branch changes a model, deploy again before pushing it.

1. Launch a Debug build once with `-InitializeCloudKitSchema YES` on an iPhone signed in to iCloud (see "Running on a device" in `AGENTS.md`). Keep it open until the log (category `CloudKitSchema`, in Xcode or the Console app) says the schema is initialized. This writes every field to the Development environment, even ones no record uses yet.
2. Check that the new fields are in Development. `cktool` needs a CloudKit management token, saved once with `xcrun cktool save-token --type management`:

   ```bash
   xcrun cktool export-schema --team-id 6XHT3APZP2 --container-id iCloud.com.spencerfeng.invoicebird \
     --environment development --output-file /tmp/development.ckdb
   ```

3. In the [CloudKit Console](https://icloud.developer.apple.com/), deploy the schema changes from Development to Production. Read the list first: deployed fields and record types can't be removed.
4. Export again with `--environment production --output-file /tmp/production.ckdb`, then compare. No output means they match:

   ```bash
   diff /tmp/development.ckdb /tmp/production.ckdb
   ```

### 1. Cut the release branch

```bash
git checkout -b release/1.0.0 main
git push origin release/1.0.0
```

Xcode Cloud picks this up automatically and builds `1.0.0 (N)` to the QA TestFlight group. No manual version bump needed — the branch name is the version.

### 2. Fix QA-reported bugs on the branch

```bash
git commit -m "Fix layout bug on checkout screen"
git push origin release/1.0.0
```

Each push produces the next build number automatically (`1.0.0 (N+1)`, `1.0.0 (N+2)`, ...). Keep committing fixes here until QA is satisfied. Don't merge to `main` yet.

### 3. Seal the approved build

Once QA gives the green light on a specific build, tag that exact commit:

```bash
git tag v1.0.0
git push origin v1.0.0
```

This triggers the **App Store Tag** workflow, which archives the tagged commit as `MARKETING_VERSION 1.0.0` and uploads it as a production-ready build.

### 4. Submit for App Store review

In App Store Connect, find the build the App Store Tag workflow uploaded and submit it for review as usual. Xcode Cloud does not auto-submit — this step is always manual.

### 5. Merge back and clean up

Only do this once App Store Connect shows the version as **Approved** (or **Ready for Sale**) — not merely "Waiting for Review" or "In Review". If Apple rejects it, you'll want the release branch and its history still around; see the next section.

```bash
git checkout main
git merge release/1.0.0
git push origin main
git branch -d release/1.0.0
```

This brings any QA fixes made on the release branch back into `main`.

## If Apple rejects the submission

Don't touch the `v1.0.0` tag — once a tag is pushed, treat it as an immutable record of that specific submission attempt. Never delete or force-move it.

### Rejection is metadata/policy only (no code change)

Fix the flagged item in App Store Connect (screenshots, description, review notes, etc.) and hit **Submit for Review** again on the same build. Nothing in Git or Xcode Cloud needs to change — the build the `v1.0.0` tag already produced is still valid.

### Rejection requires a code fix

The release branch is still there (you haven't done step 5 yet), so pick up where QA left off:

```bash
# 1. Fix the issue on the release branch
git checkout release/1.0.0
git commit -m "Fix rejected app review issue"
git push origin release/1.0.0
# -> Xcode Cloud builds the next QA build, e.g. 1.0.0 (N+4)

# 2. Once QA re-approves, tag the new commit — do NOT reuse v1.0.0
git tag v1.0.0-2
git push origin v1.0.0-2
# -> Xcode Cloud builds a new sealed archive, still MARKETING_VERSION 1.0.0
#    (ci_post_clone.sh strips the "-2" suffix before setting the version)

# 3. Submit the new build for review, then resume from step 5 above
```

If a third attempt is needed, tag `v1.0.0-3`, and so on. The App Store Tag workflow's `v*` pattern and `ci_post_clone.sh`'s suffix-stripping both already handle this — no configuration changes needed. You don't need to bump `MARKETING_VERSION` for a resubmission; Apple only requires each uploaded binary to have a higher build number than the last, which Xcode Cloud's app-wide counter already guarantees.

## Starting the next version

Repeat from step 1 with the next version number, e.g. `release/1.0.1` or `release/1.1.0`.

## Bumping the pinned Xcode version

When you want both workflows to build with a newer Xcode:

1. Update `.xcode-version` at the repo root.
2. Update the **Xcode Version** dropdown in both the Release QA and App Store Tag workflows to match.
3. Update `ProjectConfigurationTests` so it expects the new version.

Do all three together. Xcode Cloud uses the workflow dropdowns, not the file; if only one workflow is bumped, the QA build and the sealed production build stop using the same toolchain.
