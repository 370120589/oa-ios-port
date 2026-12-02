import SwiftUI

/// 通用业务列表页：对应原版 DbxxlistActivity / TztglistActivity / Gwcl*List 这一类
/// 「分页拉列表 -> 点击进详情」的页面。接口返回 ResultData + TotalCount / PageIndex / PageSize。
struct BusinessListView: View {
    let module: AppConfig.Module
    var action: String

    @AppStorage("serverIndex") private var serverIndex = 0
    @State private var rows: [Row] = []
    @State private var page = 1
    @State private var total = 0
    @State private var isLoading = false
    @State private var errorText: String?

    struct Row: Identifiable {
        let id = UUID()
        let title: String
        let subtitle: String
        let raw: [String: Any]
    }

    private var baseURL: String {
        AppConfig.servers[min(serverIndex, AppConfig.servers.count - 1)].baseURL
    }

    var body: some View {
        Group {
            if let errorText {
                EmptyHint(title: "接口未接通", detail: errorText)
            } else if rows.isEmpty && !isLoading {
                EmptyHint(title: "暂无数据", detail: "点右上角刷新，或先抓取原版报文校准字段")
            } else {
                List {
                    ForEach(rows) { row in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(row.title).font(.body)
                            if !row.subtitle.isEmpty {
                                Text(row.subtitle).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    if rows.count < total {
                        Button("加载更多（第 \(page + 1) 页）") {
                            Task { await load(next: true) }
                        }
                    }
                }
            }
        }
        .overlay { if isLoading { ProgressView() } }
        .navigationTitle(module.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { Task { await load(next: false) } } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .task { await load(next: false) }
    }

    private func load(next: Bool) async {
        isLoading = true
        defer { isLoading = false }
        let target = next ? page + 1 : 1
        do {
            let r = try await SoapClient.shared.call(
                service: module.service,
                action: action,
                params: ["pageIndex": "\(target)", "pageSize": "20"],
                baseURL: baseURL
            )
            guard let json = r.json else {
                errorText = "返回体不是 JSON：HTTP \(r.statusCode)"
                return
            }
            if let ok = json["ResultState"] as? Bool, ok == false {
                errorText = (json["ResultMessage"] as? String) ?? "服务端返回失败"
                return
            }
            total = json["TotalCount"] as? Int ?? 0
            let items = Self.parse(json["ResultData"])
            rows = next ? rows + items : items
            page = target
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
    }

    static func parse(_ any: Any?) -> [Row] {
        guard let list = any as? [[String: Any]] else { return [] }
        return list.map { dict in
            let title = ["Title", "title", "BT", "MC", "Name", "BTName"]
                .compactMap { dict[$0] as? String }.first ?? "（无标题）"
            let sub = ["Date", "RQ", "Time", "CreateTime", "FQRQ", "SendDate"]
                .compactMap { dict[$0] as? String }.first ?? ""
            return Row(title: title, subtitle: sub, raw: dict)
        }
    }
}

struct EmptyHint: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 34))
                .foregroundStyle(.secondary)
            Text(title).font(.headline)
            Text(detail)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }
}

