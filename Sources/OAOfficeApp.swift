import SwiftUI

@main
struct OAOfficeApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct RootView: View {
    @AppStorage("hasLoggedIn") private var hasLoggedIn = false

    var body: some View {
        if hasLoggedIn {
            MainTabView()
        } else {
            LoginView()
        }
    }
}

