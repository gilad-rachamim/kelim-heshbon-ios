import Foundation

struct Person: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
}

extension Person {
    /// מה כתוב על הכיסא: "חבר 2" -> "ח2", אחרת שתי האותיות הראשונות
    var seatMark: String {
        let words = name.split(separator: " ")
        if words.count > 1, let number = Int(words[words.count - 1]) { return "\(name.prefix(1))\(number)" }
        return String(name.prefix(2))
    }
}

struct Dish: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var agorot: Int
    var who: [UUID] = []      // ריק = כולם
}

struct Expense: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var agorot: Int
    var payer: UUID
    var who: [UUID] = []      // ריק = כולם
}

struct Bill: Codable, Identifiable, Equatable {
    enum Kind: String, Codable { case meal, trip }

    var id = UUID()
    var title = ""
    var created = Date()
    var kind = Kind.meal
    var people = [Person(name: "אני")]
    var byDishes = false
    var equalAgorot = 0
    var dishes: [Dish] = []
    var tipPercent = 0
    var payer: UUID?
    var manyPayers = false
    var payments: [UUID: Int] = [:]
    var expenses: [Expense] = []

    var subtotal: Int {
        switch kind {
        case .meal: return byDishes ? dishes.reduce(0) { $0 + $1.agorot } : equalAgorot
        case .trip: return expenses.reduce(0) { $0 + $1.agorot }
        }
    }

    var tipAgorot: Int { kind == .meal ? Money.tip(on: subtotal, percent: tipPercent) : 0 }
    var total: Int { subtotal + tipAgorot }

    /// משקל של כל אדם = החלק המדויק שלו (ביחידות Money.unit), כך שהעיגול קורה פעם אחת בלבד
    private func weights(of rows: [(agorot: Int, who: [UUID])]) -> [Int] {
        var w = [Int](repeating: 0, count: people.count)
        for row in rows {
            var members = people.indices.filter { row.who.contains(people[$0].id) }
            if members.isEmpty { members = Array(people.indices) }
            for i in members { w[i] += row.agorot * (Money.unit / members.count) }
        }
        return w
    }

    /// כמה כל אחד צריך לשלם (כולל טיפ), לפי סדר people
    var owed: [Int] {
        let w: [Int]
        switch kind {
        case .trip: w = weights(of: expenses.map { ($0.agorot, $0.who) })
        case .meal where byDishes: w = weights(of: dishes.map { ($0.agorot, $0.who) })
        case .meal: w = people.map { _ in 1 }
        }
        return Money.apportion(total, weights: w)
    }

    var payerID: UUID? {
        if let payer, people.contains(where: { $0.id == payer }) { return payer }
        return people.first?.id
    }

    var paid: [Int] {
        switch kind {
        case .trip:
            return people.map { p in expenses.filter { $0.payer == p.id }.reduce(0) { $0 + $1.agorot } }
        case .meal where manyPayers:
            return people.map { payments[$0.id] ?? 0 }
        case .meal:
            return people.map { $0.id == payerID ? total : 0 }
        }
    }

    /// כמה עוד חסר בתשלום (שלילי = שולם יותר מדי)
    var missing: Int { total - paid.reduce(0, +) }
    var isReady: Bool { total > 0 && people.count > 1 && missing == 0 }

    var balances: [Int] { zip(paid, owed).map { $0 - $1 } }
    var transfers: [Money.Transfer] { isReady ? Money.settle(balances) : [] }

    func name(_ id: UUID) -> String { people.first { $0.id == id }?.name ?? "?" }

    mutating func addPerson(_ raw: String) {
        guard people.count < Money.maxPeople else { return }
        let base = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        var name = base.isEmpty ? "חבר \(people.count + 1)" : String(base.prefix(20))
        let first = name
        var k = 2
        while people.contains(where: { $0.name == name }) {
            name = "\(first) \(k)"
            k += 1
        }
        people.append(Person(name: name))
    }

    func canRemove(_ id: UUID) -> Bool { people.count > 1 && !expenses.contains { $0.payer == id } }

    mutating func removePerson(_ id: UUID) {
        guard canRemove(id) else { return }
        // מנה/הוצאה שהייתה רק שלו עוברת לכולם
        people.removeAll { $0.id == id }
        for i in dishes.indices { dishes[i].who.removeAll { $0 == id } }
        for i in expenses.indices { expenses[i].who.removeAll { $0 == id } }
        payments[id] = nil
        if payer == id { payer = nil }
    }

    var displayTitle: String {
        title.isEmpty ? (kind == .meal ? "ארוחה" : "טיול") : title
    }

    var shareText: String {
        var lines = ["*\(displayTitle)*"]
        var head = "סה״כ: \(Money.shekels(total))"
        if tipAgorot > 0 { head += " (כולל טיפ \(tipPercent)%: \(Money.shekels(tipAgorot)))" }
        lines.append(head)
        lines.append("")
        lines.append("*כמה כל אחד:*")
        for (p, sum) in zip(people, owed) { lines.append("• \(p.name): \(Money.shekels(sum))") }
        if isReady {
            lines.append("")
            lines.append("*מי מעביר למי:*")
            let list = transfers
            if list.isEmpty { lines.append("הכול מאוזן, אין מה להעביר") }
            for t in list {
                lines.append("• \(people[t.from].name) ← \(people[t.to].name): \(Money.shekels(t.amount))")
            }
        }
        return lines.joined(separator: "\n")
    }
}
