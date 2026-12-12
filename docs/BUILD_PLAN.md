# Invoice app build plan

Dec 11, 2026 · @Spencer Feng

A phased task list to go from the design canvas to an App Store build. Each task is test-first (Swift Testing) where there is logic, and lists what "done" means. Phases 0 to 3 are pure logic and can start right away; UI phases follow the canvas boards named in brackets.

## How we'll work

- **Stack:** Swift 6, SwiftUI, SwiftData, Swift Testing, StoreKit 2, iOS 27.0 minimum, iPhone only, English only.
- **Layout:** an Xcode app target plus a local `InvoiceKit` Swift package. All money, tax, status, numbering and free-limit logic lives in InvoiceKit with no UI imports, so it is fast to test.
- **TDD:** write the failing test first for every InvoiceKit task. No UI tests (Spencer, 2026-12-12): screens are checked with SwiftUI previews in light and dark. The PDF gets snapshot tests.
- **Size guide:** S = under half a day, M = 1 to 2 days, L = 3 to 5 days.
- **Milestones:** M1 = make and send an invoice (phases 0 to 9). M2 = tax settings and home chart (10 to 11). M3 = paid unlock, sync, release (12 to 13).

## Phase 0: Project setup (S)

1. Create the GitHub repo, Xcode project (bundle id, iOS 27.0, Swift 6 strict concurrency) and the `InvoiceKit` package. **Needs your go-ahead.**
2. Workflow: Spencer is the sole developer and commits straight to main (no feature branches, no pull requests, no CI). Run the tests locally before each commit: swift test for InvoiceKit, and the PDF snapshot tests when the PDF changed.
3. iCloud from day one: turn on the iCloud capability with CloudKit and a container (e.g. iCloud.\<bundle id>), plus Background Modes > Remote notifications. Nothing syncs yet; this just means the setup is tested from the start.
4. SwiftLint or swift-format, a README, and a CLAUDE.md with these conventions.

Done when: an empty app launches in the simulator and the tests pass locally.

## Phase 1: Money and tax calculator (M) — InvoiceKit

1. `Money` wrapper over `Decimal` with currency code and banker's-free rounding to the currency's minor units (2 for AUD, 0 for JPY).
2. `AmountsAre` enum: exclusive, inclusive, noTax.
3. `LineCalculation`: qty × unit price, then tax per line. Exclusive: tax = net × r. Inclusive: tax = gross × r / (1 + r). No tax: 0. Round per line.
4. Multi-part rates (Canada GST + PST/QST): tax per component, each rounded, summed.
5. `InvoiceTotals`: subtotal, tax grouped by rate name and % (components as separate lines), total.

Tests: AU 10% inclusive and exclusive, UK 20%, exempt 0%, mixed rates on one invoice, rounding edge cases (0.005), Quebec GST 5% + QST 9.975%, empty invoice, zero quantity.

## Phase 2: Data model (M)

1. SwiftData models: `BusinessProfile` (country, currency, notRegistered, default Prices are, default rate, address, template, accent colour), `Client`, `Invoice`, `LineItem`, `TaxRate` (name, percent, isArchived, optional second part via components). Follow CloudKit's rules from day one even though free users never sync: every property optional or defaulted, every relationship optional, no unique constraints. Otherwise Premium users crash when sync turns on.
2. `LineItem` copies taxName and taxPercent; `Invoice.markSent()` locks them and stores `clientSnapshot` and template.
3. Derived status: Draft, Sent, Overdue (sent and past due), Paid. `markPaid(date)`, `markUnpaid()`, `markSent()`, `markNotSent()`.
4. `PostalAddress` Codable struct used by BusinessProfile and Client: street, street2, city, state, postcode, countryCode, all optional. Formatted for the PDF with CNPostalAddressFormatter in local order; the client's country is left out when it matches the business.
5. Invoice numbering: next number at creation (prefix + padded counter), editable, duplicate check.
6. Rate rules: archive a used rate instead of deleting; default rate points at a rate; rate % validated (0 to 100, up to 3 decimals).
7. One `makeContainer(sync: Bool)` factory: same schema and same store file either way, `cloudKitDatabase: .none` when off and `.private(container id)` when on, so switching never moves or loses data. Use a `VersionedSchema` and migration plan from the first model. A debug-only switch turns sync on, so sync is tested on two devices throughout development, not just in phase 12.
8. In-memory container factory for tests and previews, with sample data.

Tests: the container opens with sync off and on against the same data, status transitions and overdue by date, number increments and duplicates, editing a rate never changes a sent invoice, archive vs delete, rate validation.

## Phase 3: Country and tax word (S)

1. Country and currency from `Locale.current`, changeable by the user.
2. A small table in code mapping country to tax word (GST, VAT, Sales tax, or Tax) and "not registered" wording. No rates: the user always enters their own.
3. `TaxSetup`: turns what the user typed in onboarding into TaxRate records and sets the first as default (or sets No tax if not registered).

Tests: tax word per country with fallback to "Tax", unknown region, empty or invalid % rejected, several rates with the first as default, not registered.

## Phase 4: App shell and design system (M)

1. Tab bar (Invoices, Clients, Settings), navigation stacks.
2. Theme: teal accent (#0F766E light, #5EEAD4 dark), SF Pro Rounded headings and numbers, SF Pro body text, status colour bars, light and dark.
3. Shared controls from the iOS 27 button rules: glass circle bar buttons, main accent capsule, secondary and destructive capsules, row actions, chevron and menu rows.
4. Saving and validation rules (agreed 2026-12-12): nothing saves when a field loses focus. Setup saves per step on its main button; ✕/✓ sheets save only on ✓; Settings toggles and menus save at once; invoice drafts autosave. Buttons enable and disable live while typing, with one grey line saying what's missing; empty required fields are never red; an invalid value shows its message under the field after leaving it and clears once valid.

Done when: an empty Invoices list renders in both modes with the right controls.

## Phase 5: First launch (M) \[Onboarding, OnboardCountry, OnboardTax, OnboardTaxFilled, OnboardTaxUnreg, OnboardTaxCA, OnboardBusiness, OnboardBusinessNumbers, OnboardBusinessError, OnboardTaxError, OnboardDone\]

1. Welcome, Your business (name, email, optional logo, country picker with iPhone region first, invoice prefix and next number), Tax (Prices are, user-entered rates, second part only for CA and IN, Not registered), Finish setup, then a "You're all set" screen with Create my first invoice or Go to Invoices. No address in setup.
2. Not skippable, essentials only: business name and a tax choice are required. Each step saves on its main button; field errors show after leaving a field.
3. Before Welcome, ask the Premium check whether to show "Restoring from iCloud…" instead of setup (phase 12, case b). Until phase 12 it always returns "show setup", so the hook exists from the start.

Tests: logic only (validation rules and TaxSetup for AU, Canada two-part rate, not registered). Screens checked with previews.

## Phase 6: Clients (S) \[Clients, ClientEdit\]

List with search, add and edit client (name, email, address as separate street, suburb/city, state, postcode and country fields, notes), delete with confirmation only for clients with no invoices. Clients with invoices get Archive client instead (confirmation names the invoice count); archived clients leave the list and the New invoice picker, appear under an Archived link at the bottom of Clients, can be unarchived, and their invoices stay in the Invoices list and chart. Tests: delete vs archive rule, picker excludes archived, unarchive.

No Import from Contacts in v1 (Spencer, 2026-12-09). Editing a client never changes a sent invoice, which keeps its client snapshot.

## Phase 7: Invoice editor (L) \[InvoiceEditor, ItemEdit\]

1. New invoice: client picker, number, issue date, due date (from Payment terms in Settings, e.g. Net 14; editable), Template (↕ menu, "Default (\<Settings template>)" or any template for this invoice only; free users Classic only, a Premium template shows a See Premium note), Amounts are, notes.
2. Add item sheet: recent-item chips from past lines, description, qty stepper, unit price, unit, tax rate menu, live line total. No saved-items catalog in v1.
3. Reorder and delete lines, live totals grouped by rate, duplicate-number warning.
4. Save as draft automatically.
5. Free-cap hook: New invoice and Duplicate ask a `FreeLimit` check before creating an invoice. Until phase 12 it always allows; then it opens the PremiumLimit paywall past 2 this month.

Tests: number assigned at creation, due date from payment terms, totals by rate, a draft survives relaunch (logic in InvoiceKit).

## Phase 8: Invoice list and detail (M) \[Invoices, InvoiceDetail\]

1. List with status filter, search, status colour bars, overdue highlight, and summary tiles (Outstanding, Overdue, Drafts). Overdue is worked out from the due date when shown, with no background job.
2. Detail: PDF preview, Send invoice, Share PDF, Duplicate, Activity (created, sent, paid), Mark paid (asks for the date paid), Mark unpaid, ⋯ menu (Mark as sent / not sent, Delete draft). While the business has no address, a dismissible "Your address isn't on your invoices yet. Add address" hint links to Your business. On the free plan the delete confirmation says the invoice still counts toward this month.

Tests: status filters, Outstanding and Overdue totals, overdue by date, Mark paid and unpaid, Duplicate copies lines but gets a new number and no sent or paid dates.

## Phase 9: PDF and sending (L) \[PDF, TemplatePicker, SendSheet\]

1. `InvoicePDFView` in SwiftUI rendered with ImageRenderer into a CGContext PDF; Letter or A4 (default from region: Letter for US and Canada, A4 elsewhere; changeable in Settings); always light; multi-page when lines overflow.
2. Classic template first, then Modern, Minimal, Bold, Elegant, Compact. Accent colour: 5 presets plus a custom circle opening SwiftUI ColorPicker (no opacity); colours too light for white paper (contrast under 3:1) are darkened for text and rules. Template and colour frozen on sent invoices.
3. Logo layout \[TemplatesLogo\]: each template has a fixed logo slot and the logo scales to fit (wide or square), so nothing else moves. No logo: the business name fills the slot. The name is always printed as text too (tax invoice rules, searchable PDF). Classic and Minimal: logo top left, name below. Compact: small logo inline with the name. Elegant: centred. Modern: logo on white with a thin accent strip under the header. Bold: logo on a white tile inside the colour block.
4. What the PDF prints: business name, logo, address, email, phone, website, tax ID with its country label (ABN, VAT number, GST number, EIN), Bill to from the client snapshot, number, issue and due dates, lines, tax grouped by rate, totals, notes and payment details. Empty fields are left out, never printed as blanks. A sent invoice always renders with its frozen template, colour and client snapshot.
5. Send: MFMailComposeViewController with the PDF attached (result .sent sets sentAt), or share sheet then "Did you send it?". Default method in Settings.

Tests: snapshot test of Classic for AU and Canada (separate GST and PST lines), snapshots of all 6 templates with a wide logo, a square logo and no logo, a very light accent colour, page break test, mail result handling.

**Milestone 1 reached:** a user can set up, add a client, make an invoice, and email the PDF.

## Phase 10: Settings and tax management (M) \[Settings, BusinessProfile, TaxSettings, RateEdit, RateEditCA\]

1. Your business screen (name, email, phone, website, tax ID labelled by country such as ABN, VAT number or EIN, payment details, country change and the separate address fields). Logo: PhotosPicker or Files, then an Adjust logo sheet (free crop, pinch zoom, Auto trim and Remove background on by default (Vision foreground mask for photos, colour-key for plain backgrounds; test both), Reset, live invoice-header preview, light and dark, ✕/✓); keep the original plus the crop rect so Adjust works later. The logo row shows Add, or Adjust and Remove (Remove asks first). Also used in setup. \[LogoCrop\]
2. Settings > Tax: Prices are menu, Default rate menu, rate list, archived rates, Not registered toggle.
3. Add and edit rates (name, %, optional second part for combined taxes), archive with confirmation.
4. PDF settings: paper size, template, accent; Sending default.
5. Invoices section: Number format (prefix and next number with a preview), Currency, Amounts are default, Payment terms (e.g. Net 14, sets new invoices' due date).
6. Premium card at the top of Settings: free = Get Premium plus the "Free invoices this month" bar; Premium = Active with the iCloud sync switch. Built as a placeholder here, wired in phase 12.

Tests: number format preview and next number, payment terms to due date, tax ID label per country, logo crop rect round-trip, rate archive rules.

## Phase 11: Home income chart (M)

"Collected" bar chart with Swift Charts: 24+ months, 12 visible, scrolls and snaps by month, headline follows the visible window, current month faded and labelled "so far". Aggregation by paidAt is InvoiceKit logic with tests.

The card sits at the top of the Invoices list: "Collected · last 12 months", the headline total, a "This month" label on the current bar, no +% comparison. Tests: paid totals by month in the user's time zone, an invoice marked unpaid leaves the total, invoices of archived clients still count.

## Phase 12: Paid unlock and iCloud sync (L)

1. StoreKit 2 non-consumable, Premium screen with displayPrice (falls back to "Get Premium" if the price can't load), limit version from New invoice, Restore Purchases, StoreKit config file for tests. Premium state from Transaction.currentEntitlements at launch plus Transaction.updates, so it follows the user to a new iPhone and is removed on refund.
2. Gate Premium templates, accent colours and sync. Free users on Classic see the colour row with Ink selected; tapping another colour or the custom circle shows a "Premium colour" alert (See Premium / Not now). Free users can preview Premium templates and colours. Free cap: 2 new invoices per calendar month; editing, resending, PDFs and Mark paid never blocked; an invoice counts when it is created and deleting it never gives the slot back (Spencer, 2026-12-12), so share-then-delete can't get around the cap. Store this month's counted invoice IDs in the iCloud key-value store (Keychain fallback), so the count survives reinstall. Test the reinstall case on a real device. Settings card: Get Premium row plus a "Free invoices this month, 1 of 2" bar; the free-plan delete confirmation says the invoice still counts.
3. CloudKit sync via SwiftData when unlocked (model must already be CloudKit-safe: optional or defaulted properties, no unique constraints). The groundwork is done in phases 0 and 2; here it's only wired to Premium. Free users open the store local-only; after purchase or Restore, reopen it with CloudKit so existing invoices upload. Turning sync off keeps all data on the phone. Before release, deploy the CloudKit schema to Production in the CloudKit console (after that, fields can be added but not removed or renamed, so settle the models first). Test: a free user with data buys Premium and the data appears on a second device.
4. Sync cases to handle and test: (a) launch reads a cached Premium flag for a fast start, then confirms with StoreKit; (b) Premium on a new or reset phone: check the entitlement before onboarding and, if iCloud has data, show "Restoring from iCloud…" and skip setup once the business profile arrives; (c) free user reinstall: data only comes back from an iPhone backup, so say "Saved on this iPhone" in Settings; (d) refund or Premium removed: switch to local-only and keep everything on the phone; (e) iCloud signed out or full: stay local and show the reason in Settings; (f) two phones used free, then Premium turned on: merge, then de-duplicate the business profile and identical tax rates, and let the duplicate-number warning flag clashing invoice numbers.
5. After purchase or restore: a one-time "You're Premium" screen (what's unlocked, iCloud sync status, Done; versions for Restore and for iCloud turned off). Afterwards Settings shows "Invoice Bird Premium · Active" with the iCloud sync switch and last-synced time; counter, Premium badges and upsells disappear. \[PremiumThanks, SettingsPremium, TemplatePickerPremium\]

Tests: StoreKit config purchase, restore and refund; free cap per calendar month in the user's time zone, Duplicate counts as a new invoice, deleting never refunds, counted IDs merge as a union across devices, Keychain fallback when iCloud is off.

## Phase 13: Polish and release (L)

Accessibility (Dynamic Type, VoiceOver labels), empty and error states, app icon, privacy manifest and nutrition label, terms text saying users set their own rates, copy check (never imply we know or check tax rates: "Check with your tax office or accountant"; never imply automatic payment tracking: "Email it, then mark it paid when the money arrives"), confirm the name "Invoice Bird" in App Store Connect and do a trademark check (subtitle "Simple invoices for sole traders"), privacy policy and support URLs (required), Premium in-app purchase set up and reviewed with the first build, light and dark screenshots, TestFlight, App Store submission.

## Order and rough effort

| Phase | Size | Depends on |
| --- | --- | --- |
| 0 Setup | S | your go-ahead |
| 1 Calculator | M | 0 |
| 2 Data model | M | 1 |
| 3 Country and tax word | S | 2 |
| 4 Shell | M | 0 |
| 5 First launch | M | 3, 4 |
| 6 Clients | S | 2, 4 |
| 7 Editor | L | 2, 6 |
| 8 List and detail | M | 7 |
| 9 PDF and send | L | 8 |
| 10 Settings and tax | M | 3, 4 |
| 11 Chart | M | 8 |
| 12 Paid and sync | L | 9 |
| 13 Release | L | all |

Phases 1 to 3 and phase 4 can run in parallel.

## Decisions and open questions

- Confirmed (Spencer, 2026-12-12): Premium is exactly: unlimited invoices, the five extra templates, accent colours on every template, and iCloud sync.
- Confirmed (Spencer, 2026-12-12): no partial payments or estimates in v1. Per-invoice template override IS in v1 (Invoice.templateID, nil = follow Settings; accent colour always from Settings; frozen on send).
- Confirmed (Spencer, 2026-12-12): a client with invoices can't be deleted, only archived (drafts have no client snapshot yet, and records stay complete). Clients with no invoices can be deleted.
- Confirmed (Spencer, 2026-12-12): no Family Sharing for the Premium purchase (leave it off in App Store Connect; once on it can't be turned off).
- Confirmed (Spencer, 2026-12-12): Premium price US$19.99 (A$29.99 in Apple's matching tier), one-time. A launch-week sale price is optional. The real price comes from the App Store via displayPrice, so changing it needs no app update.
- Confirmed (Spencer, 2026-12-12): Duplicate counts as a new invoice toward the 2 free a month.
