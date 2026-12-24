# Invoice Bird design

The design for Invoice Bird, an iPhone app for sole traders to manage clients, make invoices, render them to PDF on the device and email them. This file says what each screen looks like and how it behaves. Names in square brackets (for example `[InvoiceEditor]`) are the screens listed under Boards below.

Design decisions here were made with Spencer between 7 and 13 Dec 2026. This file is the reference for the design.

## Boards

The screenshots that used to sit in `docs/design/` were removed on 2026-12-19, as some had fallen behind the app; this file describes every screen. The sample business is Australian and registered for GST (AUD, A4, "Tax Invoice"). The app uses SF Pro Rounded for headings and numbers and SF Pro for text.

| Board | What it shows |
| --- | --- |
| Onboarding | Welcome screen (step 0) |
| OnboardBusiness | Your business: Continue stays off until the name is filled |
| OnboardBusinessNumbers | Your business: invoice numbers continuing from another app |
| OnboardBusinessError | Field error on email, shown after leaving the field |
| OnboardCountry | Choose country |
| OnboardTax | Tax step, empty (Australia) |
| OnboardTaxFilled | Tax step with two rates (UK) |
| OnboardTaxCA | Tax step, Canada, GST + PST as one two-part rate |
| OnboardTaxUnreg | Tax step, not registered |
| OnboardTaxError | Rate over 100%, rate with no name |
| OnboardDone | You're All Set |
| Invoices | Invoice list (its summary card and chart are Home's since 2026-12-20) |
| InvoiceEditor | New invoice |
| ItemEdit | Add item sheet |
| InvoiceDetail | Invoice with PDF preview |
| SendSheet | Send: Apple Mail or another app |
| Clients | Clients list |
| ClientEdit | New client |
| Settings | Settings, free user |
| SettingsPremium | Settings, Premium user |
| BusinessProfile | Your business |
| LogoCrop | Adjust Logo |
| TaxSettings | Settings › Tax |
| RateEdit | Edit tax rate |
| RateEditCA | New rate with two parts |
| TemplatePicker | Template and accent colour, free user (its Ink-only colour row predates colours being free, 2026-12-19) |
| TemplatePickerPremium | Template and accent colour, Premium user |
| Premium | Premium screen |
| PremiumLimit | Premium screen after the free monthly limit |
| PremiumThanks | You're Premium (after purchase or restore) |
| PDF | Classic PDF, A4, Australian business registered for GST ("Tax Invoice") |
| TemplatesLogo | All 6 PDF templates with a logo |

## Product scope

- iPhone only, iOS 27.0 minimum, English only, App Store release.
- Everything stays on the device. No account, no server. iCloud sync is a Premium feature.
- In v1: clients, invoices with many line items, saved items to use again, QuickBooks-style tax, derived status, on-device PDF with 6 templates, email with the PDF attached, income chart, one-time Premium purchase.
- Not in v1: online payments, estimates or quotes, recurring invoices, partial payments, Import from Contacts, iPad and Mac layouts (the iPhone Duo's unfolded screen is the exception: it gets a readable width now, decided 2026-12-19), accounting exports, Family Sharing for Premium.
- The design overview once listed a discount field. No screen has one, so there is no discount in v1 unless Spencer adds it.

## Visual style

- Look: "dark premium". Full light and dark modes that follow the system. The PDF is always light.
- Type: SF Pro Rounded for headings and numbers, SF Pro for text. Both are system fonts, so Dynamic Type works and nothing is bundled.
- Accent: teal, `#0F766E` in light mode, `#5EEAD4` in dark mode. Text and icons on the accent are white in light mode and black in dark mode (white on `#5EEAD4` is only 1.5:1).
- Status colour bars on invoice rows: Draft grey, Sent blue, Overdue orange-red, Paid green, Void light grey (the whole row greyed). Light / dark: Draft #5B6576 / #9AA4B5, Sent #1D4ED8 / #60A5FA, Overdue #C2410C / #FDBA74, Paid #047857 / #5EEAD4 (the design boards' values), Void #D1D5DB / #4B5563 (not on the boards). The bar is decoration: every row also says its status in words, so colour is never the only cue (Void's faint grey is below 3:1 on purpose), and VoiceOver skips the bar. Text that names a status in colour ("Overdue 9 days", the Overdue total) uses the same status colour.
- Tab bar: iOS 27's own (filled icons, selection pill), not the boards' outline mock.
- Empty states (decided with Spencer, 2026-12-18): a screen with nothing else on it (a new Invoices or Clients tab, Archived) uses iOS's own empty view, centred, with an icon, a title and a hint. An empty part of a screen that has other content (a client's invoices, an Invoices filter with no matches) uses an empty card like the rows it stands in for: a soft accent circle with the icon, a bold line and a grey line ("No drafts / Invoices you haven't sent yet show here."). Search with no results uses iOS's own "No Results" view. Hints use the same card, with a link under its lines (the invoice screen's address hint, the Template screen's Premium card). Reviewed with Spencer (2026-12-22): every empty view has a hint saying what shows there or what to do, including Archived and the Duo's nothing-selected columns; error alerts say what to do next without "Please", and the screen shown when the app can't open its storage links to Support.
- Screen titles (decided with Spencer, 2026-12-18, replacing the heading drawn in the content): a tab screen's title is the system bar's large title, as in Mail, in SF Pro Rounded (set through UIKit's navigation bar appearance, since SwiftUI can't set its font; `NavigationBarStyle`). It sits under the bar's buttons, such as +, and shrinks into the bar as the list scrolls under the glass.
- Palette (the design boards' tokens, light / dark): page background #F4F6F9 / #0D1117 (a cool off-white, not white or the system grouped grey), cards #FFFFFF / #161B24, lines and dividers #E3E7EE / #252C38, secondary text #5B6576 / #9AA4B5, field boxes #E9EDF2 / #1C2230, errors #B42318 / #F87171. Asset catalog colours, pinned by `ThemeColorTests`.
- Cards: white, 1 pt border in the line colour, 16 pt corners, 16 pt from the screen's edges (titles and welcome-style screens 24 pt). Rows at least 46 pt tall, 14 pt in from the card's edge, 15 pt text (`.subheadline`), full-width dividers. Section captions above a card are 12 pt semibold capitals in the secondary colour; help text under a card is 12 pt. Editable values that sit on the right of a row (prefix, next number, rate) are in a grey field box with 8 pt corners.

## Buttons and controls (iOS 27 Liquid Glass)

- **Bar and sheet header buttons** (decided with Spencer, 2026-12-18, replacing the boards' drawn white circles): always the system's own glass buttons in the system bar, black (the text colour) like Mail's. Back is the system Back on pushed screens; setup's steps, which aren't pushed, have a Back button in the same place. ✕ is always on the left of a sheet's bar, black: the system close (`Button(role: .close)`) on a sheet that only shows or chooses something (Send, Premium, Country, Bill to, the PDF) or saves as you go (Manage Tax Rates), and Cancel (`role: .cancel`, an xmark) on a ✕ / ✓ sheet, where it throws changes away; both look the same. Confirm (Save, Add, Done) is the one teal bar button: a checkmark filled with the accent (`.glassProminent`), greyed when disabled. Edit, ⋯ and + are toolbar items; separate actions get separate glass, split with a fixed `ToolbarSpacer` (Edit, then ⋯, as in Mail). Tab screens use the bar's large title; setup steps show Back and the page dots in the bar.
- **Main action:** one per screen, a full-width 54 pt accent capsule with a bold label in the on-accent colour (as on the boards: a flat fill, not glass). Disabled, it turns flat line-grey with a grey label.
- **Second action:** the same capsule as a card (white, 1 pt line-colour border) with the regular label colour, as on the OnboardDone board. A destructive one has a red label and always asks for confirmation (action sheet, destructive option first).
- **In list rows:** actions have no background, just an accent label (red if destructive). Rows that push a screen show a chevron. Rows with a pull-down menu show ↕ (SwiftUI `Picker` with `.menu`).
- **Choosing one of two or three options in place** (Amounts are, Your prices are usually): the system's segmented control, `Picker` with `.segmented` (decided with Spencer, 2026-12-19, replacing one drawn to match the boards). Its look follows iOS; like the system's own it keeps its size at large text sizes, and holding a segment shows its label enlarged.
- Never: a white destructive button, a placeholder that looks like a number (no "–%"), copy that says something the app doesn't do.

## Saving and validation

- Nothing saves when a field loses focus.
- Onboarding saves each step on its main button. If the app closes mid-setup it reopens at the unfinished step.
- ✕ / ✓ sheets (New Client, Edit Rate, Add Item, Adjust Logo) save only on ✓; ✕ discards.
- Settings toggles and menus save at once.
- The invoice editor saves on ✓ like the other sheets; a new invoice exists only once ✓ has saved it.
- Buttons enable and disable live as the user types. A screen's main button has one grey line above it saying what's missing (as on the boards); a sheet's ✓ just stays off, since its empty fields already say what's needed. Tapping a grey button does nothing.
- An empty required field is never red.
- An invalid value shows its message under the field (red text with a "!" in a circle, as on the OnboardTaxError board; rate and name fields also get a thin red outline) when the user leaves the field. It clears as soon as the value is valid. VoiceOver announces it.
- Rules: business name required (trimmed). Email optional, but must look like an email if filled. Rate %: decimal keyboard, 0 to 100, up to 3 decimals. A rate name is required when a % is entered. A second part needs its own name and %. Setup needs at least one complete rate or "not registered", and every rate row needs both a name and a %, or must be removed, so nothing typed is ever dropped and the first row is always the default. The grey line above Finish says what's missing: "Enter a rate, or turn on "I'm not registered for GST"." when no % is typed anywhere, "Add the rate for GST free." for a named row (or second part) without a %, "Fill in or remove the empty rate." for a blank row, and "Fix the rate above to continue." while a field shows an error. While a rate is wrong but still being typed (its error not shown yet), the line says "Finish the rate above to continue."; email and the next invoice number work the same way ("Finish the email address to continue." until its error shows, then "Fix the email address to continue.").

## Data model (SwiftData, CloudKit-safe)

Every property optional or defaulted, every relationship optional, no unique constraints, `VersionedSchema` from the start. The current version is `SchemaV3` (saved items, 2026-12-23; `SchemaV2` added item names). An installed version is never changed in place: the old one is frozen as `SchemaV1` and `SchemaV2` are, and a new version and migration stage are added, so an update keeps everyone's data. A new field also has to be deployed to CloudKit's Production before a build with it goes out.

- **BusinessProfile:** name, email, phone, website, address (`PostalAddress`), taxID, logo (original image data + crop rect + processed image, plus the Remove background and Auto trim switches), countryCode, currencyCode, paperSize (starts as Letter for US and CA, A4 elsewhere), numberPrefix, nextInvoiceNumber, defaultAmountsAre, defaultTaxRate, notRegistered, autosavesItems (on by default), templateID, accentColor, defaultTermsDays, paymentDetails, sendMethod.
- **Client:** name (company), contactName, email, phone, address (`PostalAddress`), taxID, notes, isArchived, createdAt, invoices (nullify).
- **Invoice:** id (a UUID, stable across devices and reinstalls, for the free-plan counter; not unique-constrained), number, currencyCode, client, issueDate, dueDate, items (cascade), templateID (the invoice's own choice; nil = follow Settings), amountsAre (exclusive, inclusive, noTax), notes, sentAt, paidAt, voidedAt, sentWith (frozen on send: the template, the accent colour and a client snapshot of everything Bill to prints: name, contact, email, address, tax ID), createdAt, updatedAt. Status is derived, never stored. A new invoice takes the business's currency, Amounts are (No tax when not registered) and payment terms. Business details (name, address, tax ID, logo, payment details) are not frozen: a sent invoice's PDF shows the business as it is now, as QuickBooks does.
- **LineItem:** name (empty on items made before names, or left without one; the item then goes by its description), itemDescription (SwiftData models can't use `description`), quantity (Decimal), unitPrice (Decimal; shown as Rate), taxRate (optional link), frozenTaxParts (InvoiceKit's `TaxRateParts`, the name and % of each part, so a GST + QST line keeps both), sortIndex. A draft's line follows its rate as it is now; on a sent invoice the line uses only its frozen parts (none = no tax), frozen when the invoice is sent, or when a line is added or another tax picked after that; any other edit keeps them.
- **SavedItem:** name (or empty, going by its description), itemDescription, unitPrice (Decimal), amountsAre (how the price is written), taxRate (optional link), createdAt, lastUsedAt. Its own copy: no link to invoices either way. No tax as its amountsAre without a rate means its tax was never said (see Items); an item picked as No tax has no rate and any other amountsAre. It has no currency: the price is a number in whatever currency the invoice uses.
- **TaxRate:** name, percent (Decimal), secondPart (optional, name + %), isArchived. Delete only when no line and no saved item uses it; otherwise archive. Deleting or archiving the default rate clears the default, and Settings › Tax asks for a new one, unless not registered.
- **PostalAddress** (Codable struct): street, street2, city, state, postcode, countryCode, all optional. Field labels follow the country (Suburb and Postcode in AU, City and ZIP code in US, Town and Postcode in UK). The PDF prints it in local order with `CNPostalAddressFormatter` and leaves out the client's country when it matches the business.
- Money is `Decimal`, never `Double`. Tax is rounded per line.
- Currency: each invoice keeps the currency it was made in; Settings sets the default for new invoices. Totals never mix currencies: screens that sum across invoices (Outstanding, Overdue, the chart) group by currency.

## Tax (QuickBooks style, users enter their own rates)

- Each invoice has **Amounts are**: Exclusive of tax, Inclusive of tax, or No tax. Each line picks a tax rate from the user's list, or No tax (decided with Spencer, 2026-12-23): it counts in the subtotal, has no tax and gets no tax row, unlike a 0% rate such as GST free, which shows its own $0.00 row. Exclusive or inclusive is always the whole invoice's choice, as in QuickBooks. Totals group tax by rate.
- Switching Amounts are on an open invoice converts each line's price so its total stays, as QuickBooks does: $40 + GST 10% becomes $44 inclusive. No tax takes the price before tax, so the total drops by the tax. The line's amount is converted first, then divided by the quantity, with the fewest decimals (up to 4) that give it: 10 × $100.00 inclusive becomes 10 × $90.909. Lines with No tax or a 0% rate don't change. Unlike QuickBooks, No tax and back keeps each line's rate. Prices are always converted from what was typed, so switching back restores it exactly; a price or tax changed in the item sheet becomes the new typed one, and so does the price shown when the rate's % is edited (an item that keeps the tax it was sent with isn't affected). This is only remembered while the editor is open. Going from inclusive to exclusive, the total can move by a cent where no before-tax amount gives it ($60.00 becomes $54.55 + $5.46 = $60.01, about 1 line in 11 at 10%; up to 2 cents with a two-part rate). On quantities over about 100, 4 decimals can be too few: up to about 5 cents out per 1,000 units. Settings' defaults never convert an open invoice.
- A price of one shows the decimals it has, from the currency's own up to 4 ($90.909), in the editor and on the PDF; amounts and totals keep the currency's.
- Exclusive: tax = amount × r. Inclusive: tax = amount × r / (1 + r). Rounded per line.
- The app never supplies, suggests or checks a rate. No presets. Country only pre-fills the wording, which the user can edit, and the % field always starts empty. The table (InvoiceKit's `CountryTax`) covers: GST for Australia, New Zealand, Singapore and India; VAT for the UK, Ireland, South Africa, the UAE and the 27 EU countries; "Sales tax" for the US; Canada is headed "Tax" with the first rate pre-filled "GST" and a second part pre-filled "PST" (users in Quebec or HST provinces change it); India's first rate is pre-filled "CGST" and its second part "SGST"; every other country gets "Tax". Not-registered wording: "I'm not registered for GST", "I'm not VAT registered", otherwise "I don't charge tax" ("sales tax" in the US). Tax ID labels: ABN (AU), GST number (NZ, SG), GSTIN (IN), VAT number (UK, IE, EU, ZA), TRN (AE), GST/HST number (CA), EIN (US), otherwise "Tax ID".
- Country comes from the iPhone region (`Locale.current.region`) and currency from `Locale.current.currency`. No location permission. Changeable in setup and in Your business. A region that isn't a country (e.g. "World") leaves the country unset ("Choose country", wording falls back to "Tax"), with the currency from the iPhone's setting or USD. The country picked in setup also sets the paper size (Letter for US and CA, A4 elsewhere); changing the country later in Your business changes the currency (when the country has one) but not the paper size, which only changes in Settings, and existing rates stay.
- Two-part rates (Canada GST + PST or QST, India CGST + SGST): one rate with two parts, both charged on the pre-tax price (not compounded), each printed on its own PDF line. In setup, "+ Add a Second Part (e.g. PST/SGST)" appears only for CA and IN (a flag in code). Anyone can make a two-part rate in Settings › Tax › New Rate.
- Not registered: new invoices start with No tax, which hides their tax rows. Any invoice can still be switched to Exclusive or Inclusive.
- Wording: never imply the app knows rates. Help text: "Not sure? Check with your tax office or accountant."

## Invoice status

- Void: voidedAt (checked first, so a void invoice is never Overdue). Paid: paidAt. Overdue: sentAt, and the due date has passed: an invoice due 21 Dec turns Overdue on 22 Dec in the user's time zone (worked out when shown, no background job). Sent: sentAt. Draft: none of these.
- Cancelling: a draft can be deleted. A sent or overdue invoice can't be deleted, only voided: it stays in the app greyed out with its number, its PDF is stamped VOID, and it leaves every money total and the chart (UK VAT rules expect cancelled invoices to be kept, and Xero does the same). A paid invoice can be neither: Mark unpaid first. A void invoice can't be un-voided, marked paid or marked not sent; Duplicate makes a corrected copy with a new number.
- Apple Mail reporting `.sent` sets sentAt. After the share sheet the app asks "Did you send INV-0042?" (Yes, Mark as Sent / Not Yet).
- ⋯ menu: Mark as Sent / Mark as Not Sent, Delete (drafts) or Void Invoice (sent and overdue). Mark Paid (sent and overdue invoices only, so a paid invoice was always sent first and its details frozen) asks for the date paid; Mark Unpaid clears it. Mark as not sent makes it a draft again, following the current client, rates, template and colour.
- Numbers QuickBooks style: assigned when the invoice is created (prefix + next number), editable, a warning on duplicates. Next number = the higher of the business's stored next number (set in setup, moved on by every invoice created) and the highest existing number with the same prefix + 1, so a hand-typed INV-0042 makes the next one INV-0043, and deleting or voiding never frees a number for reuse. Each prefix counts on its own.

## Free and Premium

- **Premium:** one non-consumable purchase, StoreKit 2 directly (no RevenueCat), US$19.99 (A$29.99), no subscription, no Family Sharing. Restore Purchases in Settings and on the Premium screen. Always show StoreKit's `displayPrice`.
- Premium unlocks unlimited invoices, the 5 extra templates, Remove background for the logo (decided with Spencer, 2026-12-19; it matters most on Modern and Bold, where the logo sits on the colour band), and iCloud sync and backup. Accent colours, custom ones included, are free on both plans (decided with Spencer, 2026-12-19; they were Premium). Templates are never sold one by one. UI says "Premium", never "Paid".
- **Free:** Classic template in any colour, 2 new invoices per calendar month. An invoice counts when it's created (Duplicate counts too). Deleting or voiding never gives the slot back. Editing, resending, PDFs and Mark Paid are never blocked. The counter (this month's counted invoice IDs) lives in `NSUbiquitousKeyValueStore`, merged as a union, with a Keychain fallback, so it survives reinstall.
- The Premium screen opens from Settings, the template picker, and New invoice past the limit (limit version with "You've used your 2 free invoices for December."). It is never shown during setup.
- Premium state: `Transaction.currentEntitlements` at launch (with a cached flag for a fast start) plus `Transaction.updates`. It follows the user to a new iPhone and goes away on refund (switch to local-only and keep all data).
- After purchase or restore: a one-time You're Premium screen. Afterwards Premium is quiet: no counter, no Premium badges, no upsells, no badge anywhere else.

## iCloud sync

- One `makeContainer(sync:)`: same schema and same store file, `cloudKitDatabase: .none` for free users and `.private(containerID)` for Premium. Switching never moves or loses data.
- Premium on a new phone: check the entitlement before onboarding (a blank screen until the App Store answers). If iCloud has data, show "Restoring from iCloud…" and skip setup once the business profile arrives, even if setup has started meanwhile. Restoring shows a cloud download icon, "Restoring from iCloud…" and "Your business, invoices and clients are on their way from iCloud." After 15 seconds, or at once if sync is in trouble (setting up or downloading failed; it retries by itself), it offers "Set Up While Waiting" under "This can take a while on a slow connection.". Tapping it asks first: "Set Up While Waiting?" "You can send invoices while you wait. When your business arrives from iCloud, it replaces the one you set up here. Invoices and clients from both are kept. To avoid repeating a number, start from the number after your last invoice." (Set Up / Keep Waiting). A restore that never finishes is never a dead end. The business from iCloud always wins (every iPhone keeps the same one), and setup never changes the rates that came with it. On the iPhone that set up while waiting, its arrival shows once: "Your business arrived from iCloud. It replaces anything you set up while waiting. Invoices and clients from both are kept; check the numbers of invoices made while waiting." (OK).
- Free reinstall: data only comes back from an iPhone backup; Settings says "Saved on this iPhone".
- iCloud signed out (or restricted): stay local and show the reason in Settings. iCloud full: keep syncing (it retries by itself once there's room) and show the reason. iCloud that can't be reached for a moment doesn't turn sync off.
- Two free phones that turn on Premium: merge, then de-duplicate the business profile (the one whose setup finished, then the earliest made), identical tax rates (same name, percent and second part), and saved items alike in everything but their dates (the earliest made is kept, with the latest use). Identical rates or items made at the same moment, as on an iPhone set up from another's backup, all stay, since the two iPhones could each delete the one the other keeps. The duplicate-number warning flags clashing invoice numbers.

## Screens

### First launch (not skippable, essentials only)

Three steps with a page indicator, then a summary. No Skip. Only the business name and a tax choice are required.

1. **Welcome** [Onboarding]: "Invoices done in a minute." Three perks: "Add your clients and items", "Make a PDF invoice on your iPhone", "Email it, then mark it paid when the money arrives". Main button Get Started.
2. **Your Business** [OnboardBusiness, OnboardBusinessNumbers, OnboardBusinessError]: "This appears at the top of every invoice. You can change it later in Settings." Logo (optional, Add opens the Adjust logo sheet), Name (required), Email (optional), Country (from the iPhone region, tap to change [OnboardCountry]: "From your iPhone's region" first, then All countries with search), Currency (from the country). Invoice numbers: Prefix (default "INV-", can be blank) and Next number (default 0001, digits only, leading zeros kept) with a live preview, so people switching from another app can continue their sequence. No address in setup. Main button Continue saves.
3. **Tax** [OnboardTax, OnboardTaxFilled, OnboardTaxCA, OnboardTaxUnreg, OnboardTaxError]: "I don't charge tax" checkbox (not registered: hides the rest and says new invoices start with No tax). "Your prices are usually": Plus tax / Including tax in the system's segmented control (the board's drawn one replaced, see Buttons and controls). Your rates: Name (pre-filled tax word) and Rate % (empty), "Add Another Rate", remove buttons on extra rates. At accessibility text sizes each % goes on its own line below the name and remove button, each field with its error under it, without the column headings. The first rate is the default. For CA and IN, "+ Add a second part" with a combined line ("Charged together as GST + PST 12%"). Help text ends "Not sure? Check with your tax office or accountant." Main button Finish Setup saves.
4. **You're All Set** [OnboardDone]: "Your details are saved. You can change them any time in Settings." Summary rows (Business, Currency, First invoice, Tax). Main button Create My First Invoice (the editor, over Home); second button Go to Home.

### Home (decided with Spencer, 2026-12-20; mock-up https://claude.ai/artifact/M88mpx3J3U3iTJiAe9bQu8)

- The first tab, where the app opens. Large title Home with a + button (New invoice).
- Three tiles side by side (one under another at accessibility text sizes), over all time: Outstanding (sent and overdue, "$8,630" over "3 invoices"), Overdue (in the Overdue colour while anything is overdue, "$1,200" over "1 invoice"), Drafts ("1" over "not sent"). Void invoices count in none of them. Each opens Invoices on its chip: Outstanding on Unpaid, Overdue on Overdue, Drafts on Draft.
- Collected, on Home itself (the glance and the separate Collected screen are gone): the card's label is a period picker, "Last 12 months ⇅" in the accent, offering Last 12 months and each year, newest first, back to the first payment's; it opens on Last 12 months. Under it "Collected" over the period's total ("$43,830"), its range in the system's range format ("Apr 2026 – Mar 2027 (so far)", "Jan – Mar 2027 (so far)", "Jan – Dec 2025") and "This month $3,150" in the corner while the period includes this month. Twelve bars (Swift Charts), no scrolling; the current month's bar is faded and labelled; in this year the months still to come are fainter slots. Under it, By month: the period's months to date, newest first ("March 2027 so far  $1,750"; a month with nothing in shows $0 in grey), hidden until anything is paid. No +% comparison. Totals by paidAt.
- On the iPhone Duo's inner screen (decided with Spencer, 2026-12-21; board HomeRows, option A, on https://claude.ai/artifact/6jWeeJ9PmG6XJW1D5QdxZd): Home's content is up to 900 pt wide, not the 680 pt readable width. The tiles stay in their row, the Collected card spans the width with a taller chart, and By month's usual rows sit in two columns in one card, newest down the left, then down the right; under 4 months (a year just begun) they stay in one column (decided with Spencer, 2026-12-22). At accessibility text sizes, and folded, it is the iPhone's Home.
- No invoices at all: "No invoices yet / Tap + to make your first invoice." in place of the tiles and chart. From the first invoice on (a draft included), the tiles and chart show, zeros included.

### Invoices [Invoices]

- Large title Invoices with a + button (New invoice). Search is the system's, in the bar: hidden under the title until pulled down, as in Mail (decided with Spencer, 2026-12-18, so the list gets the room). No summary card: that is Home.
- Filter chips: All, Draft, Unpaid, Overdue (Paid removed 2026-12-20: paid invoices are in All, search and each client). Unpaid includes overdue invoices. Paid and void invoices appear under All only. Empty chips: "No drafts", "Nothing unpaid", "Nothing overdue / Sent invoices past their due date show here."
- Rows: status colour bar, client name, "INV-0042 · Sent · due 21 Dec" (overdue in red: "Overdue 9 days"; draft: "edited today"; paid: "Paid 28 Nov"), amount on the right.
- Tab bar: Home, Invoices, Clients, Settings.

### New invoice [InvoiceEditor]

- Header: ✕, "New Invoice", ✓.
- Bill to: client row (initials, name, email, chevron) opening the client picker (archived clients hidden; New client inline).
- Number (editable, duplicate warning), Issue date, Due ("Net 14 · 21 Dec 2026", from Payment terms, editable).
- Template ↕: "Default (Classic)" or any template for this invoice only. Free users can pick Classic only; Premium templates show ★ and a See Premium note.
- Amounts are: Exclusive / Inclusive / No tax, in the system's segmented control (see Buttons and controls). Switching converts the prices (see Tax).
- Items: rows with the name, the description under it in small grey text if there is one (without a name, the description takes the name's place) (decided with Spencer, 2026-12-23), "1 × $1,800.00 · GST 10%" (or "GST free", or "No tax" for an item with no tax; nothing after the price when the whole invoice is No tax), amount; reorder and delete; "+ Add item".
- Totals: Subtotal, one row per rate ("GST 10%" $180.00, "GST free 0%" $0.00; inclusive invoices say "Includes GST 10%", and their Subtotal adds up the items as shown, tax included, so it equals Total due, as QuickBooks does), Total due. The sample invoice is Australian: one line at GST 10%, one GST free.
- Notes (default text e.g. "Thanks for your business. Payment by bank transfer.").
- Saves on ✓, like every ✕ / ✓ sheet: a new invoice is created (and its number taken, and on the free plan counted) only when ✓ saves it with a client, an item and a number; ✕ leaves everything as it was. ✓ stays off until those are there, with no extra line (the empty "Choose a client" and "+ Add item" say it), as on New client. A number another invoice has shows a warning under it, never a block. Lines: tap to edit; long-press to move up, move down or delete. Past the free limit, + opens PremiumLimit instead.

### Add item [ItemEdit]

Sheet with ✕ / ✓. A new item can be filled in from the saved items (see Items; decided with Spencer, 2026-12-23): with the name empty, chips show the 3 used last, one per name (an item without a name goes by its description); typing a name shows up to 6 matches under the field instead, headed "Saved items", titles that start with what's typed first, each on one 44 pt line with just the name (or the description without one) and the price this invoice will get, so all 6 fit above the keyboard (decided with Spencer, 2026-12-23), on the screen's grey with a line between each, the name semibold and the price regular; VoiceOver reads the description too. At accessibility text sizes the price goes below the name, which may take two lines. Tapping one fills in the name, description, price and tax and hides the suggestions until the name is edited. Editing a line offers neither. They come with their own tax; one whose tax was never said (see Items) starts on the default rate, and one whose rate is archived takes the rate the sheet opened with or the user picked. The price is worked out for the open invoice's Amounts are, as switching does: $110 including GST becomes $100 on an exclusive invoice. With the same Amounts are and tax it is copied exactly; when the tax differs (an archived rate), the price before tax is kept and the new tax goes on it. Quantity goes back to 1. A converted price is worked out again from the saved one when the quantity changes, so $0.14 including 12% becomes $0.12 before tax for 1 but $0.125 for 1,000 (decided with Spencer, 2026-12-23); typing a price or picking another tax ends that. One card with Name (one line, semibold) above Description ("Description (optional)", several lines): an item needs one or the other, not both, so items made before names can still be edited and saved as they are (decided with Spencer, 2026-12-23). Then Quantity, a plain number field like Rate with no − / + (it takes parts of a unit, like 0.25 for 15 minutes of an hourly rate, up to 3 decimals; a new item starts at 1, and a quantity left empty goes back to 1), Rate (the price of one, as QuickBooks calls it; no Unit field). Tapping anywhere on the Quantity or Rate row, label included, starts typing with the cursor at the end, and while typing an ✕ at the row's end clears the number; a saved item's Rate does the same (decided with Spencer, 2026-12-24). Then the tax rates under the country's tax word ("GST", "VAT", "Sales tax", "Tax"; never "Tax rate", which would sit beside Rate), then "No tax" and "Manage Tax Rates" in the same card (decided with Spencer, 2026-12-23), live "Amount (excl. tax)", the tax and "Line total". With No tax picked it says just "Amount" and has no tax row. The tax card shows whenever the invoice charges tax, even with no rates yet, and is hidden when the invoice is No tax. A new item starts on the default rate, or on No tax without one. Manage Tax Rates opens Settings › Tax as a sheet with ✕; what was typed stays, the list follows the changes, a picked rate that was archived stays listed as archived, and one that was deleted becomes No tax. An item on a sent invoice may also list the tax it was sent with (see Invoice detail); that row replaces its own rate's when the rate was both changed and archived, unless the rate is picked. Nothing changed there alters the open invoice's Amounts are.

### Invoice detail [InvoiceDetail]

- Header: the system bar, as in Mail: Back, then Edit and ⋯ as separate glass buttons, with no title (the number is the page's first line) (decided with Spencer, 2026-12-18; the board has them in one capsule). ⋯ menu: Mark as Sent / Mark as Not Sent; Delete for drafts or Void Invoice for sent and overdue invoices (both destructive and confirmed; Void's confirmation says the invoice is kept, marked void and no longer counted as owed; on the free plan both say "It will still count as 1 of your 2 free invoices this month"). Paid invoices offer neither.
- Status beside the amount: a chip with the status word in its colour on a soft fill of the same colour, no outline (decided with Spencer, 2026-12-18; an outline of 1.5 pt fell between pixels and looked jagged).
- Summary: "INV-0042 · Northwind Studio", total, "Due 21 Dec 2026 · Net 14".
- Address hint while the business has no address (decided with Spencer, 2026-12-18): a card like the empty states, with a building icon in a soft accent circle, "Add your address", "It isn't on your invoices yet." and a teal Add Address link that pushes Your business on the same tab. ✕ dismisses it for good; saving an address hides it too.
- PDF preview card: "Tap to preview the full PDF · A4 · 1 page".
- Main button Send Invoice; second button Share PDF; Duplicate (a new draft with a new number; counts toward the free limit).
- The third button follows the status: Mark as Sent (draft), Mark Paid (sent or overdue; asks for the date, never before it was sent), Mark Unpaid (paid), none (void).
- Edit works on drafts and on sent invoices (QuickBooks style: it stays sent with its number, and what was sent is re-frozen from the edited version; Activity adds Edited). Each item keeps the tax it was sent with, whatever its rate says now, until another is picked: if the rate has changed since, the item sheet lists the sent tax first, as "GST 10% (as sent)" (decided with Spencer, 2026-12-23). An added item takes the rate as it is now. Paid invoices need Mark Unpaid first; void invoices can't be edited.
- Activity: Created, Sent and Edited (changed after sending) with times; Paid with its date (Mark Paid asks only for the day the money arrived); Voided.

### Send [SendSheet]

- Choice: Apple Mail ("Pre-filled, PDF attached, stays in this app") or Another email app ("Gmail, Outlook, Spark… via share sheet"). "Remember my choice (change in Settings)".
- Mail composer: To = client email, Subject "Invoice INV-0042 from [Your Business]", body "Hi Northwind Studio team," then, after a blank line, "Please find invoice INV-0042 for $2,580.00 AUD attached, due 21 Dec 2026." (the amount names its currency as the PDF does, decided with Spencer, 2026-12-19), PDF "INV-0042 Northwind Studio.pdf".
- Another email app: the share sheet gets the PDF and the email's message (with its subject for apps that ask), so Gmail and similar apps start the email with it (decided with Spencer, 2026-12-19). That shared message is one line, "Hi Mia, please find invoice …", as Gmail runs shared lines together whatever line breaks it gets (tried five kinds on a device); the share sheet can't fill in To, so the client's address is copied, ready to paste, and the Send sheet shows "To: …" with "The address is copied, ready to paste in To." (decided with Spencer, 2026-12-19); with no address, the subject and message are copied instead. If Mail isn't set up, offer the share sheet (a remembered Apple Mail asks again, so the Send sheet can say the address is copied). After the share sheet: "Did you send INV-0042? The other app doesn't tell us whether the email went out." Yes, mark as sent / Not yet.

### Clients [Clients, ClientEdit]

- List with + and search in the bar, as on Invoices (decided with Spencer, 2026-12-18). Tapping a client opens their screen: who they are, what they owe, New Invoice for This Client (not for archived clients) and their invoices; Edit in the bar opens the client sheet. Each row: initials, name, email, and on the right what the client owes (sent and overdue invoices; orange if any is overdue, grey when nothing is) over "N overdue", "N drafts" or "N invoices". 
- New client sheet (✕ / ✓): Company, Contact, Email, Phone; Billing address (Street, line 2, Suburb/City, State, Postcode, Country ↕ starting as the business's country: "Country starts as yours. It is left off the PDF when it matches your own."); More: Tax ID, Notes.
- Delete only for clients with no invoices. Clients with invoices get Archive Client (red, confirmed, naming the invoice count). Archived clients leave the list and the picker, sit under an Archived row at the bottom of Clients (a card row with the count in grey and a chevron, decided with Spencer, 2026-12-18), and can be unarchived. Their invoices stay in the list and the chart.
- Swipe left on a row: Delete (no invoices) or Archive, each confirmed. Edit client has the same red button at the bottom; for an archived client it is a plain (not red, not confirmed) Unarchive client button. The Archived list: swipe to Unarchive. (The archive confirmation and Archived list aren't drawn yet; they follow the button rules.)

Void invoices (a greyed "Void" row in the list, Void Invoice in the ⋯ menu, its confirmation, the VOID stamp on the PDF) aren't drawn yet either; follow the rules under Invoice status and the button rules.

### Settings [Settings, SettingsPremium]

- Your business row: logo, name, "Name, address, email, tax ID", chevron.
- Premium card. Free: whole card taps to Premium; star, "Get Premium", one line "Unlimited invoices, all templates, iCloud sync", chevron, then "Free invoices this month 1 of 2" with a progress bar and "Saved on this iPhone" (with an iPhone icon) under it. Premium: star, "Invoice Bird Premium", "Active", then an iCloud sync switch with "Synced just now" (or the reason it can't sync, or "Saved on this iPhone").
- Invoices: Number format (INV-0042), Currency, Tax (GST 10%, or Not registered; chevron to Tax, which also has the default Amounts are, decided with Spencer, 2026-12-24), Items (how many are saved, chevron to Items), Payment terms (Net 14).
- PDF & sending: Template (chevron to the picker), Paper size (Letter for US and Canada, A4 elsewhere by default), Send with (Apple Mail / other app).
- Restore Purchases.

### Your business [BusinessProfile]

- Logo: "Shown at the top of every PDF". Add, or Adjust and Remove (Remove asks first).
- Business: Name, Email, Phone, Website.
- Address: Street, line 2, Suburb, State, Postcode, Country ↕ (country change also changes currency and the tax word for new rates; existing rates stay).
- Tax: tax ID with the country's label (ABN, VAT number, GST number, EIN).
- Payment details: bank, account name, BSB / IBAN, account number (printed on the PDF).
- Saves on ✓. With unsaved edits, Back asks "Discard Changes?"; otherwise the system's back and swipe back work. The logo saves from its own sheet, at once.

### Adjust Logo [LogoCrop]

Sheet with ✕ / ✓, follows light and dark, Photos-style. The image large in the middle with a free-shape crop frame drawn as in the Photos crop screen (corner brackets, a thirds grid while dragging; drag a corner or an edge); a transparent background shows as a checkerboard. A "↺ Reset" capsule centred above the image, as in Photos, shown only once there's something to reset: a crop, or a switch moved from where Reset goes (both on with Premium; on the free plan Auto trim on and Remove background as the sheet opened, so a saved removal is never lost). "On your invoice" header preview below, with the business's own title and next number. Remove background and Auto trim are switch rows in a card at the bottom (both on by default on Premium). Remove background is Premium (decided with Spencer, 2026-12-19): on the free plan it shows ★ Premium and starts off, and turning it on opens the Premium screen (bought from there, it turns on); a logo saved with it on keeps it, and it can still be turned off. Remove background runs on the device: Vision `VNGenerateForegroundInstanceMaskRequest` for photos, colour-key for plain single-colour backgrounds. Auto trim removes plain or transparent margins. Keep the original image and crop rect so it can be adjusted again.

### Settings › Tax [TaxSettings, RateEdit, RateEditCA]

- Country (read-only here: "Change it in Your Business. It sets your currency. Your rates stay as they are.").
- "I'm not registered for GST" checkbox. Ticked, "New invoices start with No tax. You can still change this on any invoice." takes the place of the defaults below, which are kept for when it is unticked (decided with Spencer, 2026-12-24). It sets where new invoices start (a duplicate keeps its original's Amounts are) and the PDF's title (see PDF). Any invoice can still be switched to Exclusive or Inclusive, where new items start on the default rate, or on No tax without one; the default can't be chosen while ticked. The rates stay listed, as items use them.
- Defaults for new invoices: Amounts are menu (Exclusive of tax / Inclusive of tax; named as on an invoice), Default rate menu (the only place the default is chosen). "You can still change these on any invoice or item."
- Your tax rates list, Add a Rate, Archived section (with Restore).
- Edit rate (✕ / ✓): Name ("Shown on invoices next to the tax amount."), Rate %, optional second part. A used rate shows "Used on 14 invoices. Changing the % won't affect invoices you've already sent." and Archive this rate (red, confirmed). A rate saved items use says so too ("Used by 2 saved items.") and can only be archived: deleting it would quietly make them No tax. An unused rate can be deleted. If the rate was the default, the Default rate menu then shows "Choose a rate" (once registered).

### Settings › Items (decided with Spencer, 2026-12-23)

- "Autosave new items" switch, on by default, saved at once: "New items on your invoices are added to this list. Changing an item here never changes past invoices."
- When an invoice is saved (not when the item sheet closes, so a discarded invoice saves nothing), each line added in that edit joins the list with the price, Amounts are and tax it has there. Lines an edited invoice already had, and those a duplicate copies, don't. One whose name (or description without one) is already saved, ignoring case and surrounding spaces, isn't added and changes nothing on the saved item but when it was last used. With the switch off nothing is added. Items on invoices from before the list aren't imported.
- The list: a card of items A to Z, each with its name in semibold over one line of description, the price on the right and its tax under that ("GST 10%", "incl. GST 10%", "No tax"; an archived rate says so). Search in the bar looks in names and descriptions. None saved: the switch stays, over an empty card "No saved items / Items you add to an invoice are saved here. You can also tap + to add one now." (with autosave off, just "Tap + to add one.").
- + and tapping an item open New Item / Edit Item (✕ / ✓): Name, Description (optional) and, in one card, Rate, a checkbox "Price includes GST" (the country's tax word: "Price includes VAT", "Price includes sales tax", "Price includes tax") and a row "GST" with a menu of the live rates, the item's own archived one (marked) and "No tax". As QuickBooks asks it, and linked to nothing in Settings but the default rate: not to Amounts are, nor to not being registered, which hides nothing here (decided with Spencer, 2026-12-23). The rate row shows ticked or not. With No tax the box is unticked and disabled. With no rates at all the menu also has Manage Tax Rates (Settings › Tax as a sheet with ✕). A new item starts unticked, on the default rate, or on No tax without one. The same rules as an invoice's item: a name or a description, a price with up to 4 decimals. Rate is typed as on an invoice's item (see Add item). Ticking or changing the rate never converts the price. Edit has a red Delete Item, confirmed: "Deletes this item from your saved list. Invoices that already use it stay as they are."
- Autosaved from an inclusive invoice an item is ticked, from an exclusive one not, with its line's rate or No tax. No tax picked on the line stays No tax even if the invoice is then switched to No tax. A line added while the invoice is No tax, which hides the tax, has its tax "never said" unless it carries a rate other than the default; so does one left without tax on an exclusive invoice when there were no rates to pick from. The item then opens unticked on the default rate as it is at the time (No tax without one), its price before tax, and changing its price or tax is what settles it. Its name or description alone doesn't. On an inclusive invoice with no rates the item is saved as No tax instead: its price is the whole price, and a rate added later would go on top of it.
- Editing or deleting a saved item never changes an invoice, and an invoice never changes a saved item.

### Template and colour [TemplatePicker, TemplatePickerPremium]

- Templates: Classic (free), Modern, Minimal, Bold, Elegant, Compact (★ Premium). Large preview of the selected template.
- Free users: a card like the app's other hints (decided with Spencer, 2026-12-18), with a star in a soft accent circle, "Unlock every template", "One upgrade unlocks all 6 templates." and a See Premium link; no ✕. Premium templates can be previewed but not chosen.
- Accent colour: 5 preset swatches plus a rainbow custom circle that opens SwiftUI `ColorPicker` (no opacity). No box around the swatches.
- Any colour can be chosen on either plan (decided with Spencer, 2026-12-19), saved at once; on the free plan it prints on Classic. The footnote: "Classic is free, in any colour. Premium adds the other 5 templates. …"
- Colours with contrast under 3:1 on white are darkened on the PDF for text and rules.
- The template and colour are frozen on sent invoices. The business's own details aren't: a sent invoice's PDF always prints them as they are now.

### Premium [Premium, PremiumLimit, PremiumThanks]

- Premium: "Invoice Bird Premium", "Everything, with one purchase. No subscription." Benefits: Unlimited invoices ("Create as many as you need. Free includes 2 new invoices a month."), All 6 templates ("Modern, Minimal, Bold, Elegant and Compact, plus Remove background for your logo."), iCloud sync and backup ("Your invoices and clients on all your Apple devices, and safe if you change phones."). Main button with displayPrice (falls back to "Get Premium"). "One-time purchase. Price shown in your App Store currency." Restore Purchases.
- PremiumLimit: the same, headed "You've used your 2 free invoices for December."
- You're Premium: "Now unlocked" list (Unlimited invoices, All 6 templates with Choose, iCloud sync and backup with live status), Done. "Premium is yours to keep. It comes back on any iPhone signed in to the same Apple Account." Versions for Restore and for iCloud turned off: with iCloud off, the iCloud sync row says why ("Off · Saved on this iPhone", "Not signed in to iCloud · Saved on this iPhone"); the rest of the screen stays the same.

### PDF [PDF, TemplatesLogo]

- SwiftUI `InvoicePDFView` rendered with `ImageRenderer` into a `CGContext` PDF. Letter or A4. Always light. Multi-page when lines overflow ("Page 1 of 2").
- Prints: logo and business name, address, email, phone, website, tax ID with its label; the title and the number (the title is "Tax Invoice" for a business registered for tax in Australia, Singapore or the UAE, where the law requires the words, and in India, where Rule 46 calls it a tax invoice and the heading is the convention; "Invoice" otherwise, including when not registered; printed in capitals); Bill to (from the client snapshot); Issued, Due, Amount due (Bold prints the amount due large in its colour block, with its label, and the invoice number in its place below; each amount label names the currency, see Currency below); lines (Description, Qty, Rate, the tax column, Amount): under Description, the item's name in semibold with its description below it in softer text; an item without a name prints its description in regular type, so invoices made before names look the same (decided with Spencer, 2026-12-23); the tax column is headed with the country's tax word ("GST", "VAT", "Tax") and shows each line's rate name ("GST", "GST free", "GST + QST"), or "No tax" for a line without one, not a % and never a per-line tax amount, as QuickBooks does; it is left out when the invoice has no tax; "Amounts are exclusive of tax" (or inclusive); Subtotal, one tax line per rate part with the before-tax amount it was charged on ("GST 10% on $1,800.00"; two-part rates print each part, each on its own lines' amount; on inclusive invoices the Subtotal includes tax and equals the Total, and the label is "Includes GST 10% on $1,636.36", where "on" is still the amount before tax); Total; Payment details; Notes. Empty fields are left out, never printed as blanks. A void invoice's PDF is stamped VOID.
- Currency (decided with Spencer, 2026-12-19, as Xero does): the PDF names the invoice's currency once by its amounts, "AMOUNT DUE AUD", the "AMOUNT AUD" column and "Total AUD", and prints each amount with the currency's short symbol ("$2,580.00", "£", "€"; a currency with none, such as CHF, is just the number, never its code twice). Bold labels its large amount due the same way. The email names it after the amount: "$2,580.00 AUD". A client abroad can't mistake A$ for US$; the app's own screens keep the iPhone's style.
- Logo slot per template (Modern and Bold put the logo straight on their colour band instead); the logo scales to fit and takes only the width it draws, nothing else moves. No logo: the business name fills the slot. The name is always printed as text too. Classic and Minimal: logo top left, name below. Compact: small logo inline with the name. Elegant: centred. Modern: a full-width accent band with the logo straight on it and the name in white, the title and number in white on the right. Bold: an accent block with the logo straight on it, the name and a small title, then the amount due large with its due date; the number moves to the Bill to row (decided with Spencer, 2026-12-15, following board TemplatePicker over TemplatesLogo; a logo the same colour as the accent doesn't show on these two).

## Wording rules

- Never imply the app knows or checks tax rates.
- Never imply automatic payment tracking ("Email it, then mark it paid when the money arrives").
- Say "Premium", never "Paid version".
- Destructive confirmations say exactly what happens.
