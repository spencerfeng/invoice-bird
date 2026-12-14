import InvoiceKit
import SwiftData
import SwiftUI

/// First-launch setup: shows the current step and moves between them. Not skippable. Each step's view model is
/// made when its step opens; the Tax step's is kept while the country stays the same, so going back to Your
/// business and returning doesn't lose typed rates.
struct SetupView: View {
    @State private var flow: SetupFlow
    @State private var business: BusinessStepModel?
    @State private var tax: TaxStepModel?
    @State private var summary: SetupSummary?
    private let context: ModelContext
    let onGoToInvoices: () -> Void
    let onCreateFirstInvoice: () -> Void

    init(
        context: ModelContext,
        alwaysStartAtWelcome: Bool = false,
        onGoToInvoices: @escaping () -> Void,
        onCreateFirstInvoice: @escaping () -> Void = {},
    ) {
        self.onCreateFirstInvoice = onCreateFirstInvoice
        self.context = context
        _flow = State(initialValue: SetupFlow(context: context, alwaysStartAtWelcome: alwaysStartAtWelcome))
        self.onGoToInvoices = onGoToInvoices
    }

    var body: some View {
        Group {
            if flow.isRestoring {
                ProgressView("Restoring from iCloud…")
            } else {
                switch flow.step {
                case .welcome:
                    WelcomeView { flow.getStarted() }
                case .business:
                    if let business {
                        BusinessStepView(model: business, onBack: { flow.back() }, onSaved: { flow.businessSaved() })
                    }
                case .tax:
                    if let tax {
                        TaxStepView(model: tax, onBack: { flow.back() }, onFinished: { flow.taxFinished() })
                    }
                case .done:
                    if let summary {
                        SetupDoneView(
                            summary: summary,
                            onGoToInvoices: onGoToInvoices,
                            onCreateFirstInvoice: onCreateFirstInvoice,
                        )
                    }
                case nil:
                    ProgressView()
                }
            }
        }
        .task { await flow.start() }
        .task(id: flow.step) { prepare(flow.step) }
    }

    private func prepare(_ step: SetupStep?) {
        let profile = try? BusinessProfile.current(in: context)
        switch step {
        case .business:
            business = BusinessStepModel(context: context, locale: .current)
        case .tax:
            if let profile, tax?.tax != CountryTax(countryCode: profile.countryCode) {
                tax = TaxStepModel(context: context, profile: profile, locale: .current)
            }
        case .done:
            summary = profile.flatMap { try? SetupSummary(profile: $0, in: context) }
        default:
            break
        }
    }
}

#if DEBUG
    #Preview("Setup") {
        SetupView(context: AppModelContainer.preview.mainContext, alwaysStartAtWelcome: true) {}
    }

    #Preview("Setup, dark") {
        SetupView(context: AppModelContainer.preview.mainContext, alwaysStartAtWelcome: true) {}
            .preferredColorScheme(.dark)
    }
#endif
