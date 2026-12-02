import SwiftUI

struct HomeView: View {
    @AppStorage("hasLoggedIn") private var hasLoggedIn = false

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
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(s.userName.isEmpty ? "未登录" : s.userName)
                            .font(.title3.weight(.semibold))
                        Text(s.orgName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("待办统计") {
                    if counts.isEmpty {
                        Text(loading ? "加载中…" : "暂无数据")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(countKeys, id: \.0) { item in
                            HStack {
                                Text(item.1)
                                Spacer()
                                Text("\(counts[item.0] ?? 0)")
                                    .font(.body.monospacedDigit())
                                    .foregroundStyle((counts[item.0] ?? 0) > 0 ? Color.red : Color.secondary)
                            }
                        }
                    }
                }

                Section("待办事项") {
                    if todos.isEmpty {
                        Text(loading ? "加载中…" : "暂无待办")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(todos) { item in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title)
                                if !item.sub.isEmpty {
                                    Text(item.sub).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                if let errorText {
                    Section {
                        Text(errorText).font(.footnote).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("移动办公")
            .refreshable { await load() }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("退出") {
                        SessionStore.clear()
                        hasLoggedIn = false
                    }
                }
            }
            .task { await load() }
        }
    }

    private var countKeys: [(String, String)] {
        [
            ("wyswCount", "未阅收文"),
            ("wyfwCount", "未阅发文"),
            ("gwspCount", "公文审批"),
            ("ccspCount", "出差审批"),
            ("wcspCount", "外出审批"),
            ("yjbbCount", "应急报表"),
            ("bjpbCount", "报警通报")
        ]
    }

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
