import SwiftUI

struct MailView: View {
    @EnvironmentObject private var mailbox: MailboxState

    var body: some View {
        VStack(spacing: 0) {
            OANavBar(title: "在线邮件")

            ScrollView {
                VStack(spacing: 0) {
                    group {
                        NavigationLink {
                            ComposeMailView()
                        } label: {
                            OARow(icon: IconTile(name: "youjian_y"), title: "写邮件")
                        }.buttonStyle(.plain)
                        Divider().padding(.leading, 52)
                        NavigationLink(value: OAService.MailBox.unread) {
                            OARow(icon: IconTile(name: "youjian_n"), title: "未阅件",
                                  badge: mailbox.count > 0 ? "\(mailbox.count)" : nil)
                        }.buttonStyle(.plain)
                        Divider().padding(.leading, 52)
                        NavigationLink(value: OAService.MailBox.inbox) {
                            OARow(icon: IconTile(name: "youjian_c"), title: "收件箱")
                        }.buttonStyle(.plain)
                        Divider().padding(.leading, 52)
                        NavigationLink(value: OAService.MailBox.sent) {
                            OARow(icon: IconTile(name: "youjian_y"), title: "发件箱")
                        }.buttonStyle(.plain)
                    }

                    sectionHeader("应用")
                    NavigationLink {
                        MailPeopleView()
                    } label: {
                        OARow(icon: IconTile(name: "txl_liebiao_tx"), title: "联系人")
                    }.buttonStyle(.plain)
                    Divider().padding(.leading, 52)
                    NavigationLink {
                        MailGroupsView()
                    } label: {
                        OARow(icon: IconTile(name: "txl_xiangqing_cygl"), title: "邮件组")
                    }.buttonStyle(.plain)

                    sectionHeader("文件夹")
                    NavigationLink(value: OAService.MailBox.draft) {
                        OARow(icon: IconTile(name: "youjian_c"), title: "草稿箱")
                    }.buttonStyle(.plain)
                    Divider().padding(.leading, 52)
                    NavigationLink(value: OAService.MailBox.deletedInbox) {
                        OARow(icon: IconTile(name: "youjian_n"), title: "已删除收件")
                    }.buttonStyle(.plain)
                    Divider().padding(.leading, 52)
                    NavigationLink(value: OAService.MailBox.deletedSent) {
                        OARow(icon: IconTile(name: "youjian_y"), title: "已删除发件")
                    }.buttonStyle(.plain)

                    Spacer(minLength: 30)
                }
                .padding(.top, 8)
            }
            .background(OATheme.pageBG)
            .refreshable { await mailbox.refresh() }
            if mailbox.refreshFailed {
                Button("未读数更新失败，点击重试") { Task { await mailbox.refresh() } }
                    .font(.footnote).padding(8)
            }
        }
        .navigationDestination(for: OAService.MailBox.self) { box in
            MailListView(box: box, title: box.title)
        }
        .toolbar(.hidden, for: .navigationBar)
        .task { await mailbox.refresh() }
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
}
