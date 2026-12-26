import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button("חשבון חדש") {
                        store.newBill(samePeople: false)
                        dismiss()
                    }
                    .accessibilityIdentifier("newBill")
                    Button("חשבון חדש עם אותם אנשים") {
                        store.newBill(samePeople: true)
                        dismiss()
                    }
                    .accessibilityIdentifier("newBillSame")
                }
                Section("נשמרו בטלפון") {
                    ForEach(store.bills) { b in
                        Button {
                            store.currentID = b.id
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(verbatim: b.displayTitle).font(.headline)
                                    Text(b.created, style: .date).font(.subheadline)
                                }
                                Spacer()
                                Text(verbatim: Money.shekels(b.total)).monospacedDigit()
                                if b.id == store.currentID { Image(systemName: "checkmark") }
                            }
                            .foregroundStyle(Theme.ink)
                        }
                    }
                    .onDelete { offsets in
                        offsets.map { store.bills[$0].id }.forEach(store.delete)
                    }
                }
                Section {
                    Text("מחליקים על שורה כדי למחוק. בחינם, בלי הרשמה ובלי פרסומות. מיזם הכלים של גילעד רחמים.")
                        .font(.footnote)
                }
            }
            .navigationTitle("החשבונות שלי")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } }
            }
        }
    }
}
