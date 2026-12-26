import Foundation

final class Store: ObservableObject {
    @Published var bills: [Bill] { didSet { save() } }
    @Published var currentID: UUID { didSet { defaults.set(currentID.uuidString, forKey: "currentBill") } }

    private let url: URL
    private let defaults: UserDefaults

    init(url: URL? = nil, defaults: UserDefaults = .standard) {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = url ?? dir.appendingPathComponent("bills.json")
        self.url = url
        self.defaults = defaults
        var list = (try? JSONDecoder().decode([Bill].self, from: Data(contentsOf: url))) ?? []
        if list.isEmpty { list = [Bill()] }
        bills = list
        let saved = defaults.string(forKey: "currentBill").flatMap(UUID.init)
        currentID = list.first { $0.id == saved }?.id ?? list[0].id
    }

    var current: Bill {
        get { bills.first { $0.id == currentID } ?? bills[0] }
        set {
            if let i = bills.firstIndex(where: { $0.id == newValue.id }) { bills[i] = newValue }
        }
    }

    func newBill(samePeople: Bool) {
        var bill = Bill()
        bill.kind = current.kind
        if samePeople { bill.people = current.people }
        bills.insert(bill, at: 0)
        currentID = bill.id
    }

    func delete(_ id: UUID) {
        var list = bills.filter { $0.id != id }
        if list.isEmpty { list = [Bill()] }
        bills = list
        if !list.contains(where: { $0.id == currentID }) { currentID = list[0].id }
    }

    private func save() {
        try? JSONEncoder().encode(bills).write(to: url, options: .atomic)
    }

    static func resetForTests() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.removeItem(at: dir.appendingPathComponent("bills.json"))
        for key in ["currentBill", "seenGuide"] { UserDefaults.standard.removeObject(forKey: key) }
    }
}
