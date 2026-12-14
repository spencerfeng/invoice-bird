/// What the item sheet is open for.
enum ItemEditTarget: Identifiable {
    case new
    case edit(InvoiceEditorModel.Line)

    var id: String {
        switch self {
        case .new: "new"
        case let .edit(line): line.id.uuidString
        }
    }

    var line: InvoiceEditorModel.Line? {
        if case let .edit(line) = self {
            line
        } else {
            nil
        }
    }
}
