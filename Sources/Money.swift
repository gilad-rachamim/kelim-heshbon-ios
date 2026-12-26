import Foundation

/// כל הסכומים באגורות שלמות. אין Double בשום חישוב.
enum Money {
    static let maxAgorot = 10_000_000          // 100,000 ₪ לשורה
    static let maxPeople = 16
    static let unit = 720_720                  // lcm(1...16): חלקים במנה משותפת בלי שברים

    static func parse(_ text: String) -> Int? {
        var s = text.filter { !" ₪\u{00A0}\u{200E}\u{200F}".contains($0) }
        if s.isEmpty { return nil }
        if s.contains(",") {
            let thousands = s.range(of: "^[0-9]{1,3}(,[0-9]{3})+(\\.[0-9]*)?$", options: .regularExpression) != nil
            s = s.replacingOccurrences(of: ",", with: thousands ? "" : ".")
        }
        guard s.range(of: "^([0-9]+(\\.[0-9]{0,2})?|\\.[0-9]{1,2})$", options: .regularExpression) != nil else { return nil }
        let parts = s.split(separator: ".", omittingEmptySubsequences: false)
        guard let whole = Int(parts[0].isEmpty ? "0" : String(parts[0])), whole <= maxAgorot / 100 else { return nil }
        var frac = parts.count > 1 ? String(parts[1]) : ""
        while frac.count < 2 { frac += "0" }
        let value = whole * 100 + (Int(frac) ?? 0)
        return value <= maxAgorot ? value : nil
    }

    /// "1,234.50" - בלי סימן מטבע
    static func plain(_ agorot: Int) -> String {
        let a = abs(agorot)
        var whole = String(a / 100)
        var i = whole.count - 3
        while i > 0 {
            whole.insert(",", at: whole.index(whole.startIndex, offsetBy: i))
            i -= 3
        }
        let frac = a % 100
        let tail = frac == 0 ? "" : (frac < 10 ? ".0\(frac)" : ".\(frac)")
        return (agorot < 0 ? "-" : "") + whole + tail
    }

    static func shekels(_ agorot: Int) -> String { plain(agorot) + " ₪" }

    /// טיפ באחוזים, עיגול חצי כלפי מעלה לאגורה
    static func tip(on subtotal: Int, percent: Int) -> Int { (subtotal * percent + 50) / 100 }

    /// מחלקים total לפי משקלים; הסכום תמיד מדויק (שיטת השארית הגדולה, שוויון - לפי הסדר)
    static func apportion(_ total: Int, weights: [Int]) -> [Int] {
        let sum = weights.reduce(0, +)
        guard sum > 0, total > 0 else { return weights.map { _ in 0 } }
        var out: [Int] = []
        var rest: [(index: Int, remainder: Int)] = []
        for (i, w) in weights.enumerated() {
            let product = total.multipliedFullWidth(by: w)
            let r = sum.dividingFullWidth((product.high, product.low))
            out.append(r.quotient)
            rest.append((i, r.remainder))
        }
        var left = total - out.reduce(0, +)
        for item in rest.sorted(by: { $0.remainder != $1.remainder ? $0.remainder > $1.remainder : $0.index < $1.index }) {
            if left == 0 { break }
            out[item.index] += 1
            left -= 1
        }
        return out
    }

    struct Transfer: Equatable {
        let from: Int
        let to: Int
        let amount: Int
    }

    /// מינימום העברות: מחפשים את מספר הקבוצות הגדול ביותר שכל אחת מתאפסת בעצמה.
    /// balances: חיובי = מגיע לו, שלילי = חייב. הסכום חייב להיות אפס.
    static func settle(_ balances: [Int]) -> [Transfer] {
        let ids = balances.indices.filter { balances[$0] != 0 }
        let n = ids.count
        guard n > 1, n <= maxPeople, balances.reduce(0, +) == 0 else { return [] }
        let full = (1 << n) - 1
        var sum = [Int](repeating: 0, count: full + 1)
        var best = [Int](repeating: 0, count: full + 1)
        var parent = [Int](repeating: 0, count: full + 1)
        for mask in 1...full {
            let low = mask.trailingZeroBitCount
            sum[mask] = sum[mask & (mask - 1)] + balances[ids[low]]
            var top = -1
            for i in 0..<n where mask & (1 << i) != 0 {
                let prev = mask & ~(1 << i)
                if best[prev] > top {
                    top = best[prev]
                    parent[mask] = i
                }
            }
            best[mask] = top + (sum[mask] == 0 ? 1 : 0)
        }
        var groups: [[Int]] = []
        var group: [Int] = []
        var mask = full
        while mask != 0 {
            if sum[mask] == 0 && !group.isEmpty {
                groups.append(group)
                group = []
            }
            let i = parent[mask]
            group.append(ids[i])
            mask &= ~(1 << i)
        }
        if !group.isEmpty { groups.append(group) }

        var out: [Transfer] = []
        for members in groups {
            var left = members.map { (id: $0, amount: balances[$0]) }
            while let d = left.indices.filter({ left[$0].amount < 0 }).min(by: { left[$0].amount < left[$1].amount }),
                  let c = left.indices.filter({ left[$0].amount > 0 }).max(by: { left[$0].amount < left[$1].amount }) {
                let pay = min(-left[d].amount, left[c].amount)
                out.append(Transfer(from: left[d].id, to: left[c].id, amount: pay))
                left[d].amount += pay
                left[c].amount -= pay
            }
        }
        return out.sorted { $0.from != $1.from ? $0.from < $1.from : $0.to < $1.to }
    }
}
