import SwiftUI

/// 文件审批（公文承办）：GWCLService.HQ_GWCL_BJPBFWNGLB
struct DocApproveListView: View {
    @State private var items: [MailItem] = []
    @State private var loading = true
    @State private var error: String?

    var body: some View {
        Group {
            if loading {
                ProgressView("加载中…").frame(maxWidth: .infinity, maxHeight: .infinity).background(OATheme.pageBG)
            } else if let error {
                EmptyHint(text: error)
            } else if items.isEmpty {
                EmptyHint(text: "没有文件审批相关数据")
            } else {
                List(items) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.title).font(.system(size: 16))
                        if !item.summary.isEmpty {
                            Text(item.summary).font(.system(size: 13))
                                .foregroundStyle(OATheme.subText).lineLimit(2)
                        }
                        HStack(spacing: 8) {
                            Text(item.who)
                            Text(item.date)
                        }
                        .font(.caption2)
                        .foregroundStyle(OATheme.subText)
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("文件审批")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        loading = items.isEmpty
        let s = SessionStore.current
        do {
            let r = try await SoapClient.shared.call(
                service: "GWCLService",
                action: "HQ_GWCL_BJPBFWNGLB",
                args: ApiArgs.auth([
                    ("UserID", s.userID),
                    ("SSDW", s.ssdw),
                    ("QCRQ_Begin", OADate.compactYearsAgo(10)),
                    ("QCRQ_End", OADate.compact(Date())),
                    ("SPZT", "2"),
                    ("BT", ""),
                    ("pageindex", "1"),
                    ("pagesize", "20")
                ]),
                baseURL: s.baseURL,
                path: "pt/"
            )
            if let arr = r.data as? [[String: Any]] {
                items = arr.map { d in
                    let title = (d["BT"] as? String) ?? (d["Title"] as? String) ?? "（无标题）"
                    let who = (d["FQRXM"] as? String) ?? (d["AddAccName"] as? String) ?? ""
                    let date = (d["FQRQ"] as? String) ?? (d["AddTime"] as? String) ?? ""
                    let summary = (d["ZY"] as? String) ?? ""
                    return MailItem(id: UUID().uuidString, title: title, summary: summary,
                                    who: who, date: date, fjCount: 0)
                }
            } else {
                items = []
            }
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}
