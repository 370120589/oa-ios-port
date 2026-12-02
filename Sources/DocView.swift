import SwiftUI

struct DocView: View {
    var body: some View {
        VStack(spacing: 0) {
            OANavBar(title: "公文处理")

            ScrollView {
                VStack(spacing: 0) {
                    sectionTitle("公文阅办")
                    row("已阅收文") { DocListView(kind: .readReceipt) }
                    row("已阅发文") { DocListView(kind: .readSend) }

                    sectionTitle("文件审批")
                    row("本人承办") { DocListView(kind: .undertake) }
                    row("本人批阅") { DocApproveListView() }

                    sectionTitle("公文检索")
                    row("收文检索") { DocListView(kind: .searchReceipt) }
                    row("发文检索") { DocListView(kind: .searchSend) }

                    sectionTitle("常用名单")
                    row("常用名单") { DocEmptyView(title: "常用名单", hint: "常用名单里还没有记录") }

                    sectionTitle("批语管理")
                    row("批语管理") { DocEmptyView(title: "批语管理", hint: "还没有自定义批语") }

                    Spacer(minLength: 30)
                }
                .padding(.top, 8)
            }
            .background(OATheme.pageBG)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func sectionTitle(_ t: String) -> some View {
        HStack {
            Text(t).font(.system(size: 15)).foregroundStyle(OATheme.subText)
            Spacer()
        }
        .padding(.horizontal, 14)
        .frame(height: 36)
        .background(OATheme.pageBG)
    }

    private func row<V: View>(_ title: String, @ViewBuilder dest: () -> V) -> some View {
        VStack(spacing: 0) {
            NavigationLink {
                dest()
            } label: {
                HStack {
                    Text(title)
                        .font(.system(size: 17))
                        .foregroundStyle(OATheme.text)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color(white: 0.72))
                }
                .padding(.horizontal, 14)
                .frame(height: 54)
                .background(Color.white)
            }
            .buttonStyle(.plain)
            Divider()
        }
    }
}

struct ContactView: View {
    @AppStorage("hasLoggedIn") private var hasLoggedIn = false

    private let rows: [(String, String)] = [
        ("组织架构", "txl_liebiao_tx"),
        ("本单位人员", "txl_xiangqing_cygl"),
        ("常用名单", "home_cymd"),
        ("我的部门", "ybsx_cymd")
    ]

    private var s: UserSession { SessionStore.current }

    var body: some View {
        VStack(spacing: 0) {
            OANavBar(title: "通讯录")

            ScrollView {
                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(OATheme.blue)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(s.userName.isEmpty ? "未登录" : s.userName)
                                .font(.system(size: 17, weight: .semibold))
                            Text(s.orgName)
                                .font(.footnote)
                                .foregroundStyle(OATheme.subText)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 68)
                    .background(Color.white)
                    Divider()

                    ForEach(rows.indices, id: \.self) { index in
                        NavigationLink {
                            contactDestination(index)
                        } label: {
                            OARow(icon: IconTile(name: rows[index].1), title: rows[index].0)
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 52)
                    }

                    Button {
                        SessionStore.clear()
                        hasLoggedIn = false
                    } label: {
                        Text("退出登录")
                            .font(.system(size: 17))
                            .foregroundStyle(Color.red)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color.white)
                    }
                    .padding(.top, 16)

                    Spacer(minLength: 30)
                }
                .padding(.top, 8)
            }
            .background(OATheme.pageBG)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    @ViewBuilder
    private func contactDestination(_ index: Int) -> some View {
        switch index {
        case 0:
            OrgTreeView()
        case 1:
            ContactListView()
        case 2:
            DocEmptyView(title: "常用名单", hint: "常用名单里还没有记录")
        default:
            DocListView(kind: .undertake)
        }
    }
}
