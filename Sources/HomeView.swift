import SwiftUI

struct HomeView: View {
    @State private var counts: [String: Int] = [:]
    @State private var todos: [TodoItem] = []
    @State private var loading = false
    @State private var errorText: String?

    struct TodoItem: Identifiable {
        let id = UUID()
        let title: String
        let sub: String
    }

    private var s: UserSession { SessionStore.current }

    var body: some View {
        VStack(spacing: 0) {
            OANavBar(title: "移动办公平台")

            ScrollView {
                VStack(spacing: 0) {
                    grid
                        .padding(.top, 16)
                        .padding(.bottom, 18)
                        .background(Color.white)

                    pendingSection
                        .padding(.top, 10)

                    dutyRow
                        .padding(.top, 10)

                    if let errorText {
                        Text(errorText)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .padding(12)
                    }

                    Spacer(minLength: 30)
                }
            }
            .background(OATheme.pageBG)
        }
        .toolbarHiddenCompat()
        .task { await load() }
    }

    // MARK: - 首页九宫格
    struct Entry: Identifiable {
        let id = UUID()
        let title: String
        let icon: String
    }

    private let entries: [Entry] = [
        Entry(title: "未阅收文", icon: "home_wysw_two"),
        Entry(title: "未阅发文", icon: "home_wyfw_two"),
        Entry(title: "文件审批", icon: "home_wjsp_two"),
        Entry(title: "通知通告", icon: "home_tztg_two"),
        Entry(title: "外出管理", icon: "home_wcsp_two"),
        Entry(title: "备  忘  录", icon: "home_bwl_two"),
        Entry(title: "个人日记", icon: "jgrj_01"),
        Entry(title: "编辑排版", icon: "bjpb_01")
    ]

    private var grid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 18) {
            ForEach(entries) { item in
                NavigationLink {
                    entryDestination(item)
                } label: {
                    VStack(spacing: 8) {
                        Image(item.icon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 52, height: 52)
                        Text(item.title)
                            .font(.system(size: 14))
                            .foregroundStyle(OATheme.text)
                            .lineLimit(1)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
    }

    @ViewBuilder
    private func entryDestination(_ item: Entry) -> some View {
        switch item.title {
        case "通知通告":
            NoticeListView()
        case "备  忘  录":
            MemoListView()
        case "文件审批":
            DocApproveListView()
        case "未阅收文":
            DocEmptyView(title: "收文阅办", hint: "没有收文阅办相关数据")
        case "未阅发文":
            DocEmptyView(title: "发文阅办", hint: "没有发文阅办相关数据")
        case "外出管理":
            OutingMenuView()
        case "个人日记":
            DiaryView()
        case "编辑排版":
            DocEmptyView(title: "本人编辑排版", hint: "没有编辑排版文档")
        default:
            ModulePlaceholderView(title: item.title, icon: item.icon)
        }
    }

    // MARK: - 待办事项
    private var pendingSection: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image("sy_dbsx_two")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 26, height: 26)
                Text("待办事项")
                    .font(.system(size: 18, weight: .semibold))
                Spacer()
                if loading { ProgressView().scaleEffect(0.8) }
            }
            .padding(.horizontal, 14)
            .frame(height: 52)
            .background(Color.white)

            Divider()

            if todos.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "doc.text")
                        .foregroundStyle(Color(red: 0.93, green: 0.33, blue: 0.38))
                    Text("目前您没有待办事项")
                        .font(.system(size: 16))
                        .foregroundStyle(OATheme.text)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(Color.white)
            } else {
                VStack(spacing: 0) {
                    ForEach(todos) { item in
                        HStack(alignment: .top, spacing: 10) {
                            Circle().fill(OATheme.blue.opacity(0.7)).frame(width: 6, height: 6).padding(.top, 7)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title).font(.system(size: 16))
                                if !item.sub.isEmpty {
                                    Text(item.sub).font(.caption).foregroundStyle(OATheme.subText)
                                }
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        Divider().padding(.leading, 30)
                    }
                }
            }
        }
    }

    // MARK: - 值班详情
    private var dutyRow: some View {
        NavigationLink {
            DutyView()
        } label: {
            HStack(spacing: 10) {
                Image("zbpb_two")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 26, height: 26)
                Text(Self.dutyTitle())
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
    }

    private static func dutyTitle() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy-MM-dd EEEE"
        return "今日(\(f.string(from: Date())))值班详情"
    }

    // MARK: - 数据
    private func load() async {
        loading = true
        defer { loading = false }
        errorText = nil
        let base = s.baseURL

        do {
            let c = try await SoapClient.shared.call(
                service: "MainService",
                action: "GetDBSXCountV2",
                args: ApiArgs.user([], includeAccess: true),
                baseURL: base,
                path: "pt/"
            )
            if let arr = c.data as? [[String: Any]], let first = arr.first {
                var m: [String: Int] = [:]
                for (k, v) in first {
                    if let n = v as? Int { m[k] = n }
                    else if let str = v as? String, let n = Int(str) { m[k] = n }
                }
                counts = m
            }

            let list = try await SoapClient.shared.call(
                service: "MainService",
                action: "GetDBSXV2",
                args: ApiArgs.user([
                    ("pageindex", "1"),
                    ("pagesize", "10"),
                    ("BT", ""),
                    ("SPLXBH", "")
                ], includeAccess: true),
                baseURL: base,
                path: "pt/"
            )
            if let arr = list.data as? [[String: Any]] {
                todos = arr.map { d in
                    let title = ["BT", "Title", "MC", "GCMC"]
                        .compactMap { d[$0] as? String }.first ?? "（无标题）"
                    let sub = ["FSSJ", "RQ", "Date", "FQRQ", "LYSJ"]
                        .compactMap { d[$0] as? String }.first ?? ""
                    return TodoItem(title: title, sub: sub)
                }
            }
        } catch {
            errorText = error.localizedDescription
        }
    }
}

/// 功能占位页：结构与原版一致，具体业务接口待补
struct ModulePlaceholderView: View {
    let title: String
    let icon: String

    var body: some View {
        VStack(spacing: 16) {
            Image(icon)
                .resizable()
                .scaledToFit()
                .frame(width: 72, height: 72)
            Text(title).font(.title3)
            Text("该模块界面已按原版结构接入，业务数据接口尚未抓取。")
                .font(.footnote)
                .foregroundStyle(OATheme.subText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(OATheme.pageBG)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension View {
    @ViewBuilder
    func toolbarHiddenCompat() -> some View {
        self.toolbar(.hidden, for: .navigationBar)
    }
}
