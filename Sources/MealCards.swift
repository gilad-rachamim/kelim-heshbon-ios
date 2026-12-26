import SwiftUI

/// שדה סכום: שומר באגורות, מציג את מה שהוקלד
struct AmountField: View {
    let placeholder: String
    @Binding var agorot: Int
    let id: String
    var focus: FocusState<Field?>.Binding
    let field: Field
    @State var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                TextField(placeholder, text: $text)
                    .keyboardType(.decimalPad)
                    .focused(focus, equals: field)
                    .font(.title3.bold())
                    .accessibilityIdentifier(id)
                Text("₪").font(.title3)
            }
            .padding(12)
            .background(Theme.cream, in: RoundedRectangle(cornerRadius: 12))
            if !text.isEmpty && Money.parse(text) == nil {
                Text("סכום לא תקין").font(.footnote).foregroundStyle(Theme.berry)
            }
        }
        .onAppear { if agorot > 0 { text = Money.plain(agorot) } }
        .onChange(of: text) { _, new in agorot = Money.parse(new) ?? 0 }
    }
}

struct MealCards: View {
    @Binding var bill: Bill
    var focus: FocusState<Field?>.Binding
    @State var dishName = ""
    @State var dishPrice = ""
    @State var otherTip = ""

    var body: some View {
        VStack(spacing: 14) {
            food
            tip
            payment
        }
    }

    private var food: some View {
        Card(title: "מה אכלנו") {
            Picker("שיטת חלוקה", selection: $bill.byDishes) {
                Text("בשווה").tag(false)
                Text("לפי מנות").tag(true)
            }
            .pickerStyle(.segmented)
            if bill.byDishes {
                dishes
            } else {
                AmountField(placeholder: "סכום החשבון", agorot: $bill.equalAgorot, id: "amount", focus: focus, field: .amount)
            }
        }
    }

    @ViewBuilder private var dishes: some View {
        ForEach(bill.dishes) { dish in
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(verbatim: dish.title).font(.headline)
                    Spacer()
                    Text(verbatim: Money.shekels(dish.agorot)).font(.headline).monospacedDigit()
                    Button { bill.dishes.removeAll { $0.id == dish.id } } label: {
                        Image(systemName: "trash").frame(width: 36, height: 36)
                    }
                    .accessibilityLabel(Text(verbatim: "מחיקת \(dish.title)"))
                }
                ChipRow {
                    Chip(text: "כולם", on: dish.who.isEmpty) { setWho(dish.id, nil) }
                    ForEach(bill.people) { p in
                        Chip(text: p.name, on: dish.who.contains(p.id)) { setWho(dish.id, p.id) }
                    }
                }
            }
            Divider()
        }
        TextField("מנה (למשל: פיצה)", text: $dishName)
            .focused(focus, equals: .dishName)
            .padding(12)
            .background(Theme.cream, in: RoundedRectangle(cornerRadius: 12))
            .accessibilityIdentifier("dishName")
        HStack {
            TextField("מחיר", text: $dishPrice)
                .keyboardType(.decimalPad)
                .focused(focus, equals: .dishPrice)
                .padding(12)
                .background(Theme.cream, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityIdentifier("dishPrice")
            Button(action: addDish) {
                Image(systemName: "plus")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 48)
                    .background(Theme.berry.opacity((Money.parse(dishPrice) ?? 0) > 0 ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 12))
            }
            .disabled((Money.parse(dishPrice) ?? 0) == 0 || bill.dishes.count >= 100)
            .accessibilityLabel("הוספת מנה")
            .accessibilityIdentifier("addDish")
        }
        Text("אחרי ההוספה מסמנים מי אכל. מנה של כמה אנשים מתחלקת ביניהם.")
            .font(.footnote)
    }

    private func addDish() {
        guard let price = Money.parse(dishPrice), price > 0 else { return }
        let name = dishName.trimmingCharacters(in: .whitespacesAndNewlines)
        bill.dishes.append(Dish(title: name.isEmpty ? "מנה \(bill.dishes.count + 1)" : name, agorot: price))
        dishName = ""
        dishPrice = ""
    }

    private func setWho(_ dish: UUID, _ person: UUID?) {
        guard let i = bill.dishes.firstIndex(where: { $0.id == dish }) else { return }
        guard let person else { bill.dishes[i].who = []; return }
        if let j = bill.dishes[i].who.firstIndex(of: person) {
            bill.dishes[i].who.remove(at: j)
        } else {
            bill.dishes[i].who.append(person)
        }
    }

    private var tip: some View {
        Card(title: "טיפ") {
            ChipRow {
                ForEach([0, 10, 12, 15], id: \.self) { p in
                    Chip(text: p == 0 ? "בלי" : "\(p)%", on: bill.tipPercent == p) {
                        bill.tipPercent = p
                        otherTip = ""
                    }
                    .accessibilityIdentifier("tip-\(p)")
                }
            }
            HStack {
                Text("אחוז אחר")
                TextField("0", text: $otherTip)
                    .keyboardType(.numberPad)
                    .focused(focus, equals: .tip)
                    .multilineTextAlignment(.center)
                    .frame(width: 70)
                    .padding(10)
                    .background(Theme.cream, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityLabel("אחוז טיפ אחר")
                    .onChange(of: otherTip) { _, new in
                        if let n = Int(new) { bill.tipPercent = min(max(n, 0), 100) }
                    }
                Text("%")
            }
            if bill.tipAgorot > 0 {
                Text(verbatim: "טיפ \(bill.tipPercent)%: \(Money.shekels(bill.tipAgorot)) · סה״כ \(Money.shekels(bill.total))")
                    .font(.headline)
            }
        }
    }

    private var payment: some View {
        Card(title: "מי שילם") {
            ChipRow {
                ForEach(bill.people) { p in
                    Chip(text: p.name, on: !bill.manyPayers && bill.payerID == p.id) {
                        bill.manyPayers = false
                        bill.payer = p.id
                    }
                }
                Chip(text: "כמה אנשים", on: bill.manyPayers) { bill.manyPayers = true }
            }
            if bill.manyPayers {
                ForEach(bill.people) { p in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: "\(p.name) שילם")
                        AmountField(placeholder: "0", agorot: paymentBinding(p.id), id: "pay-\(p.name)", focus: focus, field: .pay(p.id))
                    }
                }
                if bill.missing != 0 {
                    Text(verbatim: bill.missing > 0 ? "חסרים עוד \(Money.shekels(bill.missing))" : "שולמו \(Money.shekels(-bill.missing)) יותר מהחשבון")
                        .font(.headline)
                        .foregroundStyle(Theme.berry)
                        .accessibilityIdentifier("missing")
                }
            }
        }
    }

    private func paymentBinding(_ id: UUID) -> Binding<Int> {
        Binding(get: { bill.payments[id] ?? 0 }, set: { bill.payments[id] = $0 })
    }
}
