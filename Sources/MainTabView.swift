import SwiftUI

struct MainTabView: View {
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
        }
        .tint(OATheme.blue)
    }
}
