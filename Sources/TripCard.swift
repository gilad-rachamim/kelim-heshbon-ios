import SwiftUI

struct TripCard: View {
    @Binding var bill: Bill
    @State var editing: Expense?

    var body: some View {
        Card(title: "הוצאות הטיול") {
            if bill.expenses.isEmpty {
                Text("דלק, כניסה, אוכל בדרך: כל מי ששילם משהו, מוסיפים כאן.")
            }
            ForEach(bill.expenses) { e in
                Button { editing = e } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(verbatim: e.title).font(.headline)
                            Spacer()
                            Text(verbatim: Money.shekels(e.agorot)).font(.headline).monospacedDigit()
                        }
                        Text(verbatim: "שילם: \(bill.name(e.payer)) · בשביל: \(e.who.isEmpty ? "כולם" : e.who.map { bill.name($0) }.joined(separator: ", "))")
                            .font(.subheadline)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider()
            }
            Button {
                editing = Expense(title: "", agorot: 0, payer: bill.payerID ?? UUID())
            } label: {
                BigButtonLabel(text: "הוצאה חדשה", icon: "plus.circle.fill")
            }
            .disabled(bill.expenses.count >= 200)
            .accessibilityIdentifier("addExpense")
        }
        .sheet(item: $editing) { e in ExpenseSheet(bill: $bill, expense: e) }
    }
}

struct ExpenseSheet: View {
    @Binding var bill: Bill
    @State var expense: Expense
    @Environment(\.dismiss) var dismiss
    @State var amount = ""

    private var exists: Bool { bill.expenses.contains { $0.id == expense.id } }

    var body: some View {
        NavigationStack {
            Form {
                Section("על מה") {
                    TextField("למשל: דלק", text: $expense.title).accessibilityIdentifier("expTitle")
                    TextField("כמה (₪)", text: $amount)
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("expAmount")
                }
                Section("מי שילם") {
                    ChipRow {
                        ForEach(bill.people) { p in
                            Chip(text: p.name, on: expense.payer == p.id) { expense.payer = p.id }
                        }
                    }
                }
                Section("בשביל מי") {
                    ChipRow {
                        Chip(text: "כולם", on: expense.who.isEmpty) { expense.who = [] }
                        ForEach(bill.people) { p in
                            Chip(text: p.name, on: expense.who.contains(p.id)) {
                                if let i = expense.who.firstIndex(of: p.id) { expense.who.remove(at: i) } else { expense.who.append(p.id) }
                            }
                        }
                    }
                }
                if exists {
                    Button("מחיקת ההוצאה", role: .destructive) {
                        bill.expenses.removeAll { $0.id == expense.id }
                        dismiss()
                    }
                }
            }
            .navigationTitle("הוצאה")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("שמירה", action: save)
                        .disabled((Money.parse(amount) ?? 0) == 0)
                        .accessibilityIdentifier("expSave")
                }
            }
        }
        .onAppear { if expense.agorot > 0 { amount = Money.plain(expense.agorot) } }
    }

    private func save() {
        guard let value = Money.parse(amount), value > 0 else { return }
        var e = expense
        e.agorot = value
        e.title = e.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if e.title.isEmpty { e.title = "הוצאה" }
        if let i = bill.expenses.firstIndex(where: { $0.id == e.id }) {
            bill.expenses[i] = e
        } else {
            bill.expenses.append(e)
        }
        dismiss()
    }
}
