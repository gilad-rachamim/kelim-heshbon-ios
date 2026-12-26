import SwiftUI

/// קצה קרוע של קבלה
struct Receipt: Shape {
    func path(in r: CGRect) -> Path {
        let teeth = max(Int(r.width / 14), 1)
        let w = r.width / CGFloat(teeth)
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY + 8))
        for i in 0..<teeth {
            p.addLine(to: CGPoint(x: r.minX + w * (CGFloat(i) + 0.5), y: r.minY))
            p.addLine(to: CGPoint(x: r.minX + w * CGFloat(i + 1), y: r.minY + 8))
        }
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - 8))
        for i in 0..<teeth {
            p.addLine(to: CGPoint(x: r.maxX - w * (CGFloat(i) + 0.5), y: r.maxY))
            p.addLine(to: CGPoint(x: r.maxX - w * CGFloat(i + 1), y: r.maxY - 8))
        }
        p.closeSubpath()
        return p
    }
}

struct ReceiptPaper: View {
    let bill: Bill

    var body: some View {
        let owed = bill.owed
        let paid = bill.paid
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: bill.displayTitle)
                .font(.title3.bold())
                .frame(maxWidth: .infinity)
            Text(verbatim: "סה״כ \(Money.shekels(bill.total))")
                .font(.headline)
                .frame(maxWidth: .infinity)
            dashes
            Text("כמה כל אחד").font(.headline)
            ForEach(Array(bill.people.enumerated()), id: \.element.id) { i, p in
                VStack(alignment: .leading, spacing: 0) {
                    line(p.name, Money.shekels(owed[i]))
                    if bill.kind == .trip || bill.manyPayers {
                        Text(verbatim: "שילם \(Money.shekels(paid[i]))")
                            .font(.footnote)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("owed-\(i)")
            }
            if bill.isReady {
                dashes
                Text("מי מעביר למי").font(.headline)
                let list = bill.transfers
                if list.isEmpty {
                    Text("הכול מאוזן, אין מה להעביר")
                }
                ForEach(Array(list.enumerated()), id: \.offset) { i, t in
                    line("מ\(bill.people[t.from].name) אל \(bill.people[t.to].name)", Money.shekels(t.amount))
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("transfer-\(i)")
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 18)
        .padding(.vertical, 24)
        .background(Theme.paper, in: Receipt())
    }

    private var dashes: some View {
        Line()
            .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
            .frame(height: 2)
            .opacity(0.4)
            .accessibilityHidden(true)
    }

    private func line(_ a: String, _ b: String) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(verbatim: a).lineLimit(1)
                Spacer(minLength: 12)
                Text(verbatim: b).bold().monospacedDigit().lineLimit(1)
            }
            VStack(alignment: .leading) {
                Text(verbatim: a)
                Text(verbatim: b).bold().monospacedDigit()
            }
        }
    }
}

struct Line: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.midY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        }
    }
}

struct ResultView: View {
    let bill: Bill
    @Environment(\.openURL) var openURL
    @State var noWhatsApp = false
    @State var picture: Image?

    var body: some View {
        if bill.total > 0 {
            VStack(spacing: 10) {
                ReceiptPaper(bill: bill)
                    .shadow(color: Theme.ink.opacity(0.15), radius: 8, y: 4)
                if bill.people.count < 2 {
                    Text("מוסיפים עוד אדם לשולחן כדי לחלק.").font(.headline)
                }
                Button(action: whatsApp) {
                    BigButtonLabel(text: "שליחה בווטסאפ", icon: "paperplane.fill", fill: Color(red: 0.04, green: 0.45, blue: 0.30))
                }
                .accessibilityIdentifier("whatsapp")
                ShareLink(item: bill.shareText) {
                    BigButtonLabel(text: "שיתוף כטקסט", icon: "square.and.arrow.up", fill: .white, ink: Theme.berry)
                }
                if let picture {
                    ShareLink(item: picture, preview: SharePreview(bill.displayTitle, image: picture)) {
                        BigButtonLabel(text: "שיתוף כתמונה של קבלה", icon: "photo", fill: .white, ink: Theme.berry)
                    }
                }
            }
            .task(id: bill) { render() }
            .alert("ווטסאפ לא נמצא בטלפון", isPresented: $noWhatsApp) {
                Button("סגור", role: .cancel) {}
            } message: {
                Text("אפשר להשתמש בכפתור \"שיתוף כטקסט\".")
            }
        }
    }

    @MainActor private func render() {
        let view = ReceiptPaper(bill: bill)
            .frame(width: 390)
            .padding(16)
            .background(Theme.berry)
            .environment(\.layoutDirection, .rightToLeft)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        picture = renderer.uiImage.map { Image(uiImage: $0) }
    }

    private func whatsApp() {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        let text = bill.shareText.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
        guard let url = URL(string: "whatsapp://send?text=\(text)") else { return }
        openURL(url) { ok in if !ok { noWhatsApp = true } }
    }
}
