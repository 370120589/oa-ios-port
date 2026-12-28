import SwiftUI

struct MainTabView: View {
    @Environment(\.scenePhase) private var phase
    @StateObject private var mailbox = MailboxState()
    @State private var selection = 0

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack { HomeView() }.tag(0)
                .tabItem { Label("首页", systemImage: "house") }
            NavigationStack { DocView() }.tag(1)
                .tabItem { Label("公文处理", systemImage: "doc.text") }
            NavigationStack { ContactView() }.tag(2)
                .tabItem { Label("通讯录", systemImage: "person.2") }
            NavigationStack { MailView() }.tag(3)
                .tabItem { Label("在线邮件", systemImage: "envelope") }
                .badge(mailbox.count)
        }
        .environmentObject(mailbox)
        .task(id: phase) {
            guard phase == .active else { return }
            while !Task.isCancelled {
                await mailbox.refresh()
                do { try await Task.sleep(nanoseconds: 60_000_000_000) } catch { break }
            }
        }
        .tint(OATheme.blue)
    }
}
