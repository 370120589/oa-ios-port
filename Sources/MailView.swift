import SwiftUI

struct MailView: View {
    @State private var unread: Int = 0
    @State private var loading = false

    private var s: UserSession { SessionStore.current }

    var body: some View {
        VStack(spacing: 0) {
            OANavBar(title: "在线邮件")

            ScrollView {
                VStack(spacing: 0) {
                    group {
                        NavigationLink {
                            ModulePlaceholderView(title: "写邮件", icon: "youjian_y")
                        } label: {
                            OARow(icon: IconTile(name: "youjian_y"), title: "写邮件")
                        }.buttonStyle(.plain)
                        Divider().padding(.leading, 52)
                        NavigationLink {
                            ModulePlaceholderView(title: "未阅件", icon: "youjian_n")
                        } label: {
                            OARow(icon: IconTile(name: "youjian_n"), title: "未阅件",
                                  badge: unread > 0 ? "\(unread)" : nil)
                        }.buttonStyle(.plain)
                        Divider().padding(.leading, 52)
                        NavigationLink {
                            ModulePlaceholderView(title: "收件箱", icon: "youjian_c")
                        } label: {
                            OARow(icon: IconTile(name: "youjian_c"), title: "收件箱")
                        }.buttonStyle(.plain)
                        Divider().padding(.leading, 52)
                        NavigationLink {
                            ModulePlaceholderView(title: "发件箱", icon: "youjian_y")
                        } label: {
                            OARow(icon: IconTile(name: "youjian_y"), title: "发件箱")
                        }.buttonStyle(.plain)
                    }

                    sectionHeader("应用")
                    NavigationLink {
                        ModulePlaceholderView(title: "联系人", icon: "txl_liebiao_tx")
                    } label: {
                        OARow(icon: IconTile(name: "txl_liebiao_tx"), title: "联系人")
                    }.buttonStyle(.plain)
                    Divider().padding(.leading, 52)
                    NavigationLink {
                        ModulePlaceholderView(title: "邮件组", icon: "txl_xiangqing_cygl")
                    } label: {
                        OARow(icon: IconTile(name: "txl_xiangqing_cygl"), title: "邮件组")
                    }.buttonStyle(.plain)

                    sectionHeader("文件夹")
                    ForEach(["草稿箱", "已删除收件", "已删除发件"], id: \.self) { name in
                        NavigationLink {
                            ModulePlaceholderView(title: name, icon: "youjian_c")
                        } label: {
                            OARow(icon: IconTile(name: "youjian_c"), title: name)
                        }.buttonStyle(.plain)
                        Divider().padding(.leading, 52)
                    }

                    Spacer(minLength: 30)
                }
                .padding(.top, 8)
            }
            .background(OATheme.pageBG)
        }
        .toolbar(.hidden, for: .navigationBar)
        .task { await loadUnread() }
    }

    private func group<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
    }

    private func sectionHeader(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(.system(size: 15))
                .foregroundStyle(OATheme.subText)
            Spacer()
        }
        .padding(.horizontal, 14)
        .frame(height: 36)
        .background(OATheme.pageBG)
    }

    private func loadUnread() async {
        loading = true
        defer { loading = false }
        do {
            let r = try await SoapClient.shared.call(
                service: "ZXYJService",
                action: "GetZXYJWDCount",
                args: ApiArgs.auth([
                    ("UserID", s.userID)
                ]),
                baseURL: s.baseURL,
                path: "pt/"
            )
            if let n = r.data as? Int {
                unread = n
            } else if let str = r.data as? String, let n = Int(str) {
                unread = n
            }
        } catch {
            // 未阅件计数取不到时保持为空
        }
    }
}
