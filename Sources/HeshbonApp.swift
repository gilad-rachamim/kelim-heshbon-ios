import SwiftUI

@main
struct HeshbonApp: App {
    @StateObject private var store: Store

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["UITEST_RESET"] == "1" { Store.resetForTests() }
        #endif
        _store = StateObject(wrappedValue: Store())
    }

    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                .preferredColorScheme(.light)
                .tint(Theme.berry)
        }
    }
}
