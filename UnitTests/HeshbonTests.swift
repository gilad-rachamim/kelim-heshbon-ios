import XCTest
@testable import Heshbon

final class HeshbonTests: XCTestCase {
    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
    }

    private func bill(_ names: [String]) -> Bill {
        var b = Bill()
        b.people = names.map { Person(name: $0) }
        return b
    }

    func testParse() {
        XCTAssertEqual(Money.parse("12"), 1200)
        XCTAssertEqual(Money.parse("12.5"), 1250)
        XCTAssertEqual(Money.parse("12,05"), 1205)
        XCTAssertEqual(Money.parse("1,200"), 120000)
        XCTAssertEqual(Money.parse("1,234.56 ₪"), 123456)
        XCTAssertEqual(Money.parse(".5"), 50)
        XCTAssertEqual(Money.parse("0.29"), 29)
        XCTAssertNil(Money.parse(""))
        XCTAssertNil(Money.parse("1.234"))
        XCTAssertNil(Money.parse("-3"))
        XCTAssertNil(Money.parse("abc"))
        XCTAssertNil(Money.parse("999999999999999999999"))
    }

    func testFormat() {
        XCTAssertEqual(Money.shekels(0), "0 ₪")
        XCTAssertEqual(Money.shekels(5), "0.05 ₪")
        XCTAssertEqual(Money.shekels(123450), "1,234.50 ₪")
        XCTAssertEqual(Money.plain(100_000_000), "1,000,000")
    }

    func testEvenSplitRounding() {
        XCTAssertEqual(Money.apportion(10000, weights: [1, 1, 1]), [3334, 3333, 3333])
        XCTAssertEqual(Money.apportion(2, weights: [1, 1, 1]), [1, 1, 0])
        XCTAssertEqual(Money.apportion(100, weights: [0, 0]), [0, 0])
        XCTAssertEqual(Money.apportion(1000, weights: [1, 3]), [250, 750])
    }

    func testApportionAlwaysExact() {
        for total in [1, 7, 99, 10001, 123457, 1_000_000_000] {
            for n in 1...16 {
                let parts = Money.apportion(total, weights: Array(repeating: Money.unit, count: n))
                XCTAssertEqual(parts.reduce(0, +), total)
                XCTAssertLessThanOrEqual(parts.max()! - parts.min()!, 1)
            }
        }
    }

    func testTipRounding() {
        XCTAssertEqual(Money.tip(on: 10000, percent: 12), 1200)
        XCTAssertEqual(Money.tip(on: 5, percent: 10), 1)     // 0.5 אגורה מתעגלת למעלה
        XCTAssertEqual(Money.tip(on: 4, percent: 10), 0)
    }

    func testMealEqualWithTip() {
        var b = bill(["א", "ב", "ג"])
        b.equalAgorot = 10000
        b.tipPercent = 10
        XCTAssertEqual(b.total, 11000)
        XCTAssertEqual(b.owed, [3667, 3667, 3666])
        XCTAssertEqual(b.transfers, [Money.Transfer(from: 1, to: 0, amount: 3667), Money.Transfer(from: 2, to: 0, amount: 3666)])
    }

    func testDishesShared() {
        var b = bill(["א", "ב", "ג"])
        b.byDishes = true
        let ids = b.people.map(\.id)
        b.dishes = [Dish(title: "פיצה", agorot: 6000, who: [ids[0], ids[1]]),
                    Dish(title: "סלט", agorot: 3000, who: [ids[2]]),
                    Dish(title: "שתייה", agorot: 1000)]
        XCTAssertEqual(b.owed.reduce(0, +), 10000)
        XCTAssertEqual(b.owed, [3334, 3333, 3333])
        b.tipPercent = 15
        XCTAssertEqual(b.owed.reduce(0, +), 11500)
    }

    func testDishRoundingDoesNotPileUpOnOnePerson() {
        var b = bill(["א", "ב", "ג"])
        b.byDishes = true
        b.dishes = (0..<3).map { Dish(title: "\($0)", agorot: 100) }
        XCTAssertEqual(b.owed, [100, 100, 100])
    }

    func testManyPayers() {
        var b = bill(["א", "ב"])
        b.equalAgorot = 10000
        b.manyPayers = true
        b.payments = [b.people[0].id: 3000]
        XCTAssertEqual(b.missing, 7000)
        XCTAssertFalse(b.isReady)
        XCTAssertTrue(b.transfers.isEmpty)
        b.payments[b.people[1].id] = 7000
        XCTAssertEqual(b.transfers, [Money.Transfer(from: 0, to: 1, amount: 2000)])
    }

    func testTrip() {
        var b = bill(["א", "ב", "ג"])
        b.kind = .trip
        let ids = b.people.map(\.id)
        b.expenses = [Expense(title: "דלק", agorot: 30000, payer: ids[0]),
                      Expense(title: "כניסה", agorot: 8000, payer: ids[1], who: [ids[1], ids[2]])]
        XCTAssertEqual(b.owed, [10000, 14000, 14000])
        XCTAssertEqual(b.balances, [20000, -6000, -14000])
        XCTAssertEqual(b.transfers.count, 2)
    }

    private func check(_ balances: [Int], count: Int, file: StaticString = #filePath, line: UInt = #line) {
        let list = Money.settle(balances)
        XCTAssertEqual(list.count, count, file: file, line: line)
        var left = balances
        for t in list {
            XCTAssertGreaterThan(t.amount, 0, file: file, line: line)
            left[t.from] += t.amount
            left[t.to] -= t.amount
        }
        XCTAssertTrue(left.allSatisfy { $0 == 0 }, file: file, line: line)
    }

    func testMinimumTransfers() {
        check([0, 0], count: 0)
        check([500, -500], count: 1)
        check([300, -100, -200], count: 2)
        // חמדנות רגילה נותנת כאן 4; שתי קבוצות נפרדות מאפשרות 3
        check([600, 400, -400, -300, -300], count: 3)
        check([100, 200, 300, -300, -200, -100], count: 3)
        check(Array(repeating: 100, count: 8) + Array(repeating: -100, count: 8), count: 8)
        check([1500] + Array(repeating: -100, count: 15), count: 15)
    }

    func testPeople() {
        var b = bill(["אני"])
        b.addPerson("")
        b.addPerson("אני")
        XCTAssertEqual(b.people.map(\.name), ["אני", "חבר 2", "אני 2"])
        for _ in 0..<30 { b.addPerson("") }
        XCTAssertEqual(b.people.count, Money.maxPeople)
        XCTAssertEqual(Set(b.people.map(\.name)).count, Money.maxPeople)
    }

    func testRemovePerson() {
        var b = bill(["א", "ב"])
        b.dishes = [Dish(title: "x", agorot: 100, who: [b.people[1].id])]
        b.removePerson(b.people[1].id)
        XCTAssertEqual(b.people.count, 1)
        XCTAssertTrue(b.dishes[0].who.isEmpty)
        XCTAssertFalse(b.canRemove(b.people[0].id))
    }

    func testShareText() {
        var b = bill(["דני", "נועה"])
        b.equalAgorot = 9000
        XCTAssertTrue(b.shareText.contains("נועה ← דני: 45 ₪"))
    }

    func testSeatMark() {
        XCTAssertEqual(Person(name: "חבר 2").seatMark, "ח2")
        XCTAssertEqual(Person(name: "דני").seatMark, "דנ")
    }

    func testSaveAndLoad() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).json")
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let store = Store(url: url, defaults: defaults)
        store.current.equalAgorot = 4200
        store.newBill(samePeople: true)
        let again = Store(url: url, defaults: defaults)
        XCTAssertEqual(again.bills.count, 2)
        XCTAssertEqual(again.currentID, store.currentID)
        XCTAssertEqual(again.bills[1].equalAgorot, 4200)
        again.delete(again.bills[0].id)
        again.delete(again.bills[0].id)
        XCTAssertEqual(again.bills.count, 1)
        XCTAssertEqual(again.current.total, 0)
    }
}
