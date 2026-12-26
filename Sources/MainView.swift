import SwiftUI

enum Field: Hashable {
    case title, newName, amount, dishName, dishPrice, tip, pay(UUID)
}

struct MainView: View {
    @EnvironmentObject var store: Store
    @AppStorage("seenGuide") private var seenGuide = false
    @State var showGuide = false
    @State var showHistory = false
    @State var editing: Person?
    @State var newName = ""
    @FocusState private var focus: Field?

    private var bill: Binding<Bill> {
        Binding(get: { store.current }, set: { store.current = $0 })
    }

    var body: some View {
        NavigationStack {
            screen.toolbar(.hidden, for: .navigationBar)
        }
    }

    private var screen: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: 14) {
                    Picker("סוג החשבון", selection: bill.kind) {
                        Text("מסעדה").tag(Bill.Kind.meal)
                        Text("טיול").tag(Bill.Kind.trip)
                    }
                    .pickerStyle(.segmented)

                    TextField("שם לחשבון (לא חובה)", text: bill.title)
                        .focused($focus, equals: .title)
                        .multilineTextAlignment(.center)
                        .font(.headline)

                    TableView(bill: store.current) { editing = $0 }

                    addPersonRow

                    Group {
                        if store.current.kind == .meal {
                            MealCards(bill: bill, focus: $focus)
                        } else {
                            TripCard(bill: bill)
                        }
                    }
                    .id(store.currentID)

                    ResultView(bill: store.current)
                }
                .padding(14)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Theme.cream.ignoresSafeArea())
        .foregroundStyle(Theme.ink)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("סיום") { focus = nil }
            }
        }
        .sensoryFeedback(.success, trigger: store.current.isReady) { old, new in !old && new }
        .sheet(isPresented: $showHistory) { HistoryView() }
        .sheet(item: $editing) { person in PersonSheet(bill: bill, person: person) }
        .fullScreenCover(isPresented: $showGuide) {
            GuideView {
                seenGuide = true
                showGuide = false
            }
        }
        .onAppear { if !seenGuide { showGuide = true } }
    }

    private var header: some View {
        HStack {
            Button { showHistory = true } label: { headerIcon("list.bullet.rectangle.portrait") }
                .accessibilityLabel("החשבונות שלי")
                .accessibilityIdentifier("history")
            Spacer()
            Text("חלוקת חשבון")
                .font(.title2.bold())
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
                .background(Theme.paper, in: Capsule())
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button { showGuide = true } label: { headerIcon("questionmark") }
                .accessibilityLabel("איך משתמשים")
                .accessibilityIdentifier("help")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .background(Gingham().ignoresSafeArea(edges: .top))
    }

    private func headerIcon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.title3.bold())
            .foregroundStyle(Theme.berry)
            .frame(width: 44, height: 44)
            .background(Theme.paper, in: Circle())
    }

    private var addPersonRow: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                TextField("שם (לא חובה)", text: $newName)
                    .focused($focus, equals: .newName)
                    .submitLabel(.done)
                    .onSubmit(add)
                    .padding(12)
                    .background(.white, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityIdentifier("newName")
                Button(action: add) {
                    Image(systemName: "person.badge.plus")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 48)
                        .background(Theme.berry, in: RoundedRectangle(cornerRadius: 12))
                }
                .disabled(store.current.people.count >= Money.maxPeople)
                .accessibilityLabel("הוספת אדם")
                .accessibilityIdentifier("addPerson")
            }
            Text(verbatim: store.current.people.count >= Money.maxPeople
                 ? "הגעתם למקסימום: \(Money.maxPeople) אנשים"
                 : "נוגעים בכיסא כדי לשנות שם או להסיר")
                .font(.footnote)
                .foregroundStyle(Theme.ink.opacity(0.7))
        }
    }

    private func add() {
        store.current.addPerson(newName)
        newName = ""
    }
}

struct PersonSheet: View {
    @Binding var bill: Bill
    let person: Person
    @Environment(\.dismiss) var dismiss
    @State var name = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("שם", text: $name).accessibilityIdentifier("personName")
                if bill.canRemove(person.id) {
                    Button("להסיר מהחשבון", role: .destructive) {
                        bill.removePerson(person.id)
                        dismiss()
                    }
                    .accessibilityIdentifier("removePerson")
                } else {
                    Text(verbatim: bill.people.count < 2 ? "חייב להישאר לפחות אדם אחד." : "אי אפשר להסיר: יש הוצאות בטיול ששולמו על ידו.")
                }
            }
            .navigationTitle("מי יושב כאן?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("שמירה") {
                        let clean = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(20))
                        if !clean.isEmpty, let i = bill.people.firstIndex(where: { $0.id == person.id }) {
                            bill.people[i].name = clean
                        }
                        dismiss()
                    }
                }
                ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } }
            }
        }
        .onAppear { name = person.name }
        .presentationDetents([.medium, .large])
    }
}
