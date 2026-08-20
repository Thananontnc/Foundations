import SwiftUI

@main
struct FoundationRootApp: App {
    @State private var store = LoanStore()

    var body: some Scene {
        WindowGroup {
            RootView(store: store)
        }
    }
}

/// Gates the app on having a loan — there is no house to show without one.
struct RootView: View {
    @Bindable var store: LoanStore

    var body: some View {
        if store.loan?.isValid == true {
            HomeView(store: store)
                .transition(.opacity)
        } else {
            SetupView(existing: store.loan) { loan in
                withAnimation(.easeInOut) { store.loan = loan }
            }
        }
    }
}
