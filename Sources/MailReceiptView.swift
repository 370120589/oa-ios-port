import SwiftUI

struct MailReceiptView: View {
    let receipt: MailReceipt
    let finish: () -> Void
    let edit: (String?) -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label(receipt.allSucceeded ? "全部发送成功" : "请核对发送结果",
                          systemImage: receipt.allSucceeded ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(receipt.allSucceeded ? Color.green : Color.orange)
                    Text("已确认成功 \(receipt.confirmed.count) / \(receipt.requested.count) 人")
                    if !receipt.message.isEmpty { Text(receipt.message) }
                    if !receipt.allSucceeded {
                        Text("重新发送前请核对发件箱，避免重复发送。")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section("收件人") {
                    ForEach(receipt.entries) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            Text([entry.name, entry.account].filter { !$0.isEmpty }.joined(separator: " · "))
                            Text(entry.status).font(.subheadline)
                                .foregroundStyle(entry.succeeded ? Color.green : Color.orange)
                        }
                    }
                    ForEach(receipt.unconfirmed, id: \.self) { account in
                        Text("\(account) · 未返回发送结果").foregroundStyle(.orange)
                    }
                }
                if !receipt.allSucceeded {
                    Section {
                        if let retry = receipt.retryAccounts {
                            Button("仅保留失败账号，返回编辑") { edit(retry) }
                        }
                        Button("返回编辑，保留全部收件人") { edit(nil) }
                    }
                }
            }
            .navigationTitle("邮件发送情况")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(receipt.allSucceeded ? "完成" : "关闭邮件") { finish() }
                }
            }
        }
        .interactiveDismissDisabled()
    }
}
