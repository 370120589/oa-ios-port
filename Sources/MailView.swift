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
                        NavigationLink {
                            MailListView(box: .unread, title: "未阅件")
                        } label: {
                            OARow(icon: IconTile(name: "youjian_n"), title: "未阅件",
                                  badge: mailbox.count > 0 ? "\(mailbox.count)" : nil)
                        }.buttonStyle(.plain)
                        Divider().padding(.leading, 52)
                        NavigationLink {
                            MailListView(box: .inbox, title: "收件箱")
                        } label: {
                            OARow(icon: IconTile(name: "youjian_c"), title: "收件箱")
                        }.buttonStyle(.plain)
                        Divider().padding(.leading, 52)
                        NavigationLink {
                            MailListView(box: .sent, title: "发件箱")
                        } label: {
                            OARow(icon: IconTile(name: "youjian_y"), title: "发件箱")
                        }.buttonStyle(.plain)
                    }

                    sectionHeader("应用")
                    NavigationLink {
                        MailContactListView(kind: .contact)
                    } label: {
                        OARow(icon: IconTile(name: "txl_liebiao_tx"), title: "联系人")
                    }.buttonStyle(.plain)
                    Divider().padding(.leading, 52)
                    NavigationLink {
                        MailContactListView(kind: .group)
                    } label: {
                        OARow(icon: IconTile(name: "txl_xiangqing_cygl"), title: "邮件组")
                    }.buttonStyle(.plain)

                    sectionHeader("文件夹")
                    NavigationLink {
                        MailListView(box: .draft, title: "草稿箱")
                    } label: {
                        OARow(icon: IconTile(name: "youjian_c"), title: "草稿箱")
                    }.buttonStyle(.plain)
                    Divider().padding(.leading, 52)
                    NavigationLink {
                        MailListView(box: .deletedInbox, title: "已删收件")
                    } label: {
                        OARow(icon: IconTile(name: "youjian_n"), title: "已删除收件")
                    }.buttonStyle(.plain)
                    Divider().padding(.leading, 52)
                    NavigationLink {
                        MailListView(box: .deletedSent, title: "已删发件")
                    } label: {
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
