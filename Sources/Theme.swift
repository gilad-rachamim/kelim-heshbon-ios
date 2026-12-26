import SwiftUI

enum Theme {
    static let berry = Color(red: 0.66, green: 0.06, blue: 0.24)
    static let cream = Color(red: 1.0, green: 0.96, blue: 0.92)
    static let paper = Color(red: 1.0, green: 0.99, blue: 0.97)
    static let ink = Color(red: 0.19, green: 0.11, blue: 0.11)
    static let oak = Color(red: 0.80, green: 0.56, blue: 0.32)
    static let oakDark = Color(red: 0.55, green: 0.34, blue: 0.16)
    static let lemon = Color(red: 1.0, green: 0.77, blue: 0.15)
}

/// מפת משבצות
struct Gingham: View {
    var cell: CGFloat = 16
    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.berry))
            var x: CGFloat = 0
            while x < size.width {
                ctx.fill(Path(CGRect(x: x, y: 0, width: cell, height: size.height)), with: .color(.white.opacity(0.13)))
                x += cell * 2
            }
            var y: CGFloat = 0
            while y < size.height {
                ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: cell)), with: .color(.white.opacity(0.13)))
                y += cell * 2
            }
        }
        .accessibilityHidden(true)
    }
}

struct Card<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.title3.bold()).accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.white, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: Theme.ink.opacity(0.08), radius: 8, y: 3)
    }
}

struct Chip: View {
    let text: String
    let on: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(verbatim: text)
                .font(.callout.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(minHeight: 40)
                .foregroundStyle(on ? Color.white : Theme.ink)
                .background(on ? Theme.berry : Theme.cream, in: Capsule())
                .overlay(Capsule().stroke(Theme.berry.opacity(on ? 0 : 0.35)))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

struct ChipRow<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) { content }.padding(2)
        }
    }
}

struct BigButtonLabel: View {
    let text: String
    let icon: String
    var fill = Theme.berry
    var ink = Color.white
    var body: some View {
        Label(text, systemImage: icon)
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(ink)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(fill, in: RoundedRectangle(cornerRadius: 14))
    }
}
