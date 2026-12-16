import InvoiceKit
import SwiftUI

/// A template's outline (board TemplatePicker): the shape of its header in the accent, grey lines for the rest.
struct TemplateThumbnail: View {
    let template: InvoiceTemplate
    let accent: Color

    var body: some View {
        ZStack(alignment: .top) {
            Color.white
            VStack(alignment: template == .elegant ? .center : .leading, spacing: 5) {
                header
                Group {
                    line(0.7)
                    line(0.5)
                }
                Spacer().frame(height: 4)
                line(0.85)
                line(0.85)
                line(0.85)
                HStack {
                    Spacer()
                    Capsule().fill(accent).frame(width: 30, height: 5)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 8)
        }
        .frame(width: 88, height: 112)
        .clipShape(.rect(cornerRadius: 8))
        .accessibilityHidden(true)
    }

    @ViewBuilder private var header: some View {
        switch template {
        case .classic:
            Rectangle().fill(accent).frame(height: 2).padding(.top, 14).padding(.horizontal, -8)
        case .modern:
            Rectangle().fill(accent).frame(height: 14).padding(.horizontal, -8)
        case .minimal:
            Color.clear.frame(height: 14)
        case .bold:
            Rectangle().fill(accent).frame(height: 28).padding(.horizontal, -8)
        case .elegant:
            Rectangle().fill(accent).frame(width: 30, height: 2).padding(.top, 14)
        case .compact:
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 2).fill(accent).frame(width: 10, height: 10)
                line(0.4)
            }
            .padding(.top, 8)
        }
    }

    private func line(_ share: CGFloat) -> some View {
        Capsule().fill(Color(white: 0.88)).frame(width: 72 * share, height: 4)
    }
}
