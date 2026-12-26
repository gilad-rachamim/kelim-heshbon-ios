import SwiftUI

/// השולחן: מבט מלמעלה, כיסא לכל אדם
struct TableView: View {
    let bill: Bill
    let onSeat: (Person) -> Void

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let count = max(bill.people.count, 1)
            let seat = min(72, max(34, side * 2.3 / CGFloat(count + 3)))
            let radius = side / 2 - seat / 2 - 14
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let owed = bill.owed
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Theme.oak, Theme.oakDark], center: .center, startRadius: 0, endRadius: side * 0.45))
                    .frame(width: (radius - seat / 2 - 8) * 2, height: (radius - seat / 2 - 8) * 2)
                    .shadow(color: .black.opacity(0.25), radius: 10, y: 6)
                    .position(center)
                VStack(spacing: 2) {
                    Text(verbatim: bill.kind == .meal ? "על השולחן" : "בטיול")
                        .font(.system(size: 14, weight: .semibold))
                    Text(verbatim: Money.shekels(bill.total))
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .minimumScaleFactor(0.4)
                        .lineLimit(1)
                }
                .foregroundStyle(.white)
                .frame(width: max(60, (radius - seat) * 1.5))
                .position(center)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("tableTotal")

                ForEach(Array(bill.people.enumerated()), id: \.element.id) { i, person in
                    let angle = Double(i) / Double(count) * 2 * Double.pi + Double.pi / 2
                    Button { onSeat(person) } label: {
                        VStack(spacing: 1) {
                            Text(verbatim: String(person.name.prefix(2)))
                                .font(.system(size: seat * 0.36, weight: .bold))
                                .foregroundStyle(Theme.berry)
                                .frame(width: seat, height: seat)
                                .background(Theme.paper, in: Circle())
                                .overlay(Circle().stroke(Theme.berry, lineWidth: 3))
                            if count <= 8 && bill.total > 0 && i < owed.count {
                                Text(verbatim: Money.plain(owed[i]))
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.ink)
                                    .padding(.horizontal, 6)
                                    .background(Theme.lemon, in: Capsule())
                                    .fixedSize()
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .position(x: center.x + radius * CGFloat(cos(angle)), y: center.y + radius * CGFloat(sin(angle)))
                    .accessibilityLabel(Text(verbatim: "\(person.name), \(Money.shekels(i < owed.count ? owed[i] : 0))"))
                    .accessibilityIdentifier("seat-\(i)")
                }
            }
            .animation(.spring(duration: 0.4), value: bill.people.count)
        }
        .frame(height: 320)
    }
}
