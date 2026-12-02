import SwiftUI

struct DocView: View {
    private let rows: [(String, String)] = [
        ("公文阅办", "ybsx_gwyb"),
        ("文件审批", "ybsx_wjsp"),
        ("公文检索", "ybsx_gwjs"),
        ("常用名单", "ybsx_cymd"),
        ("批语管理", "ybsx_py")
    ]

    var body: some View {
        VStack(spacing: 0) {
            OANavBar(title: "公文处理")

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(rows.indices, id: \.self) { index in
                        NavigationLink {
                            ModulePlaceholderView(title: rows[index].0, icon: rows[index].1)
                        } label: {
                            OARow(icon: IconTile(name: rows[index].1), title: rows[index].0)
                        }
                        .buttonStyle(.plain)
                        if index < rows.count - 1 {
                            Divider().padding(.leading, 52)
                        }
                    }
                }
                .padding(.top, 8)
                Spacer(minLength: 30)
            }
            .background(OATheme.pageBG)
        }
        .toolbar(.hidden, for: .navigationBar)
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
        if index <= 1 {
            ContactListView()
        } else {
            ModulePlaceholderView(title: rows[index].0, icon: rows[index].1)
        }
    }
}
