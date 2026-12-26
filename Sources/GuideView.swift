import SwiftUI

struct GuideView: View {
    let done: () -> Void
    @State var page = 0

    let pages = [
        ("person.3.fill", "מושיבים את כולם", "כל אחד מקבל כיסא סביב השולחן. נוגעים בכיסא כדי לתת לו שם."),
        ("fork.knife", "מה אכלו, ומי שילם", "מחלקים בשווה או לפי מנות, מוסיפים טיפ ומסמנים מי שילם. בטיול מוסיפים כל הוצאה בנפרד."),
        ("arrow.left.arrow.right", "מי מעביר למי", "הקבלה למטה מראה כמה כל אחד, עם מעט ככל האפשר העברות. שולחים לקבוצה בווטסאפ."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("דלג", action: done)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding()
                    .accessibilityIdentifier("skipGuide")
            }
            ScrollView {
                VStack(spacing: 18) {
                    Image(systemName: pages[page].0)
                        .font(.system(size: 56))
                        .foregroundStyle(Theme.berry)
                        .accessibilityHidden(true)
                    Text(verbatim: pages[page].1).font(.title.bold())
                    Text(verbatim: pages[page].2).font(.title3)
                }
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.ink)
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(Theme.paper, in: Receipt())
                .padding(20)
            }
            Button {
                if page < pages.count - 1 { page += 1 } else { done() }
            } label: {
                BigButtonLabel(text: page < pages.count - 1 ? "הבא" : "מתחילים", icon: "chevron.left", fill: Theme.lemon, ink: Theme.ink)
            }
            .accessibilityIdentifier("nextGuide")
            .padding(20)
        }
        .background(Gingham(cell: 28).ignoresSafeArea())
    }
}
