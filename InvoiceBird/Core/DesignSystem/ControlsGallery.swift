#if DEBUG
    import SwiftUI

    /// Every shared row control, for checking light and dark in previews.
    private struct ControlsGallery: View {
        @State private var amountsAre = "Exclusive of tax"
        @State private var confirmingVoid = false
        @State private var showingSheet = true

        var body: some View {
            NavigationStack {
                List {
                    Section("Rows that push a screen show a chevron") {
                        NavigationLink("Tax") { Text("Tax") }
                        NavigationLink("Template") { Text("Template") }
                    }
                    Section("Rows with a menu show ↕") {
                        Picker("Amounts are", selection: $amountsAre) {
                            ForEach(["Exclusive of tax", "Inclusive of tax", "No tax"], id: \.self, content: Text.init)
                        }
                        .pickerStyle(.menu)
                    }
                    Section("Row actions") {
                        RowActionButton(title: "Add Item", systemImage: "plus") {}
                        RowActionButton(title: "Archive This Rate", role: .destructive) {}
                    }
                    Section("Field error") {
                        TextField("Rate", text: .constant("110"))
                            .fieldBox(isInvalid: true)
                            .fieldError("Enter a rate from 0 to 100%.")
                    }
                }
                .navigationTitle("Controls")
                // Bar buttons are the system's: separate glass for Edit and ⋯, as on an invoice.
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) { Button("Edit") {}.barButtonColour() }
                    ToolbarSpacer(.fixed, placement: .topBarTrailing)
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button("Mark as Sent") {}
                            Button("Void Invoice", role: .destructive) { confirmingVoid = true }
                        } label: {
                            Label("More actions", systemImage: "ellipsis")
                        }
                        .barButtonColour()
                    }
                }
                .confirmDestructive(
                    "Void Invoice",
                    isPresented: $confirmingVoid,
                    message: "INV-0042 stays in your list, marked void, and is no longer counted as owed.",
                ) {}
                .sheet(isPresented: $showingSheet) {
                    NavigationStack {
                        Form { TextField("Company", text: .constant("")) }
                            .navigationTitle("New Client")
                            .navigationBarTitleDisplayMode(.inline)
                            .sheetActions(canConfirm: false, onCancel: { showingSheet = false }, onConfirm: {})
                    }
                }
            }
        }
    }

    #Preview("Controls") {
        ControlsGallery()
    }

    #Preview("Controls, dark") {
        ControlsGallery()
            .preferredColorScheme(.dark)
    }
#endif
