import SwiftUI

// MARK: - 通用空态与加载
struct EmptyHint: View {
    var text: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 34))
                .foregroundStyle(Color(white: 0.78))
            Text(text)
                .font(.system(size: 16))
                .foregroundStyle(OATheme.subText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(OATheme.pageBG)
    }
}

// MARK: - 通知通告
struct NoticeListView: View {
    @State private var items: [NoticeItem] = []
    @State private var loading = false
    @State private var error: String?

    var body: some View {
        Group {
            if loading {
                ProgressView("加载中…").frame(maxWidth: .infinity, maxHeight: .infinity).background(OATheme.pageBG)
            } else if let error {
                EmptyHint(text: error)
            } else if items.isEmpty {
                EmptyHint(text: "目前没有通知通告")
            } else {
                List(items) { item in
                    NavigationLink {
                        NoticeDetailView(item: item)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.title)
                                .font(.system(size: 16))
                                .foregroundStyle(OATheme.text)
                            HStack(spacing: 6) {
                                Text(item.dept)
                                Text(item.date)
                            }
                            .font(.caption)
                            .foregroundStyle(OATheme.subText)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("通知通告")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        loading = items.isEmpty
        do { items = try await OAService.notices() } catch { self.error = error.localizedDescription }
        loading = false
    }
}

struct NoticeDetailView: View {
    let item: NoticeItem

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(item.title)
                    .font(.system(size: 20, weight: .semibold))
                VStack(alignment: .leading, spacing: 8) {
                    infoRow("发布部门", item.dept)
                    infoRow("发布日期", item.date)
                    infoRow("签发人", item.signer)
                    infoRow("承办人", item.handler)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 10))
                Text("正文内容需在原版「通知通告详情」接口中获取，本页先呈现公文头部信息。")
                    .font(.footnote)
                    .foregroundStyle(OATheme.subText)
            }
            .padding(16)
        }
        .background(OATheme.pageBG)
        .navigationTitle("通知通告")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func infoRow(_ k: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(k).foregroundStyle(OATheme.subText).frame(width: 70, alignment: .leading)
            Text(v.isEmpty ? "—" : v).foregroundStyle(OATheme.text)
            Spacer()
        }
        .font(.system(size: 15))
    }
}

// MARK: - 邮件列表
struct MailListView: View {
    let box: OAService.MailBox
    let title: String

    @State private var items: [MailItem] = []
    @State private var loading = false
    @State private var error: String?

    var body: some View {
        Group {
            if loading {
                ProgressView("加载中…").frame(maxWidth: .infinity, maxHeight: .infinity).background(OATheme.pageBG)
            } else if let error {
                EmptyHint(text: error)
            } else if items.isEmpty {
                EmptyHint(text: "没有相关数据")
            } else {
                List(items) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .top) {
                            Text(item.title)
                                .font(.system(size: 16))
                                .foregroundStyle(OATheme.text)
                            Spacer()
                            if item.fjCount > 0 {
                                Image(systemName: "paperclip")
                                    .font(.caption)
                                    .foregroundStyle(OATheme.subText)
                            }
                        }
                        if !item.summary.isEmpty {
                            Text(item.summary)
                                .font(.system(size: 13))
                                .foregroundStyle(OATheme.subText)
                                .lineLimit(2)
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
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        loading = items.isEmpty
        do { items = try await OAService.mail(box: box) } catch { self.error = error.localizedDescription }
        loading = false
    }
}

// MARK: - 通讯录
struct ContactListView: View {
    @State private var items: [ContactItem] = []
    @State private var loading = false
    @State private var error: String?

    var body: some View {
        Group {
            if loading {
                ProgressView("加载中…").frame(maxWidth: .infinity, maxHeight: .infinity).background(OATheme.pageBG)
            } else if let error {
                EmptyHint(text: error)
            } else if items.isEmpty {
                EmptyHint(text: "没有相关数据")
            } else {
                List(items) { item in
                    HStack(spacing: 12) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(OATheme.blue)
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 8) {
                                Text(item.name).font(.system(size: 16))
                                Text(item.account).font(.caption).foregroundStyle(OATheme.subText)
                            }
                            HStack(spacing: 8) {
                                Text(item.dept)
                                if !item.phone.isEmpty { Text(item.phone) }
                            }
                            .font(.caption)
                            .foregroundStyle(OATheme.subText)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("通讯录")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async {
        loading = items.isEmpty
        do { items = try await OAService.contacts() } catch { self.error = error.localizedDescription }
        loading = false
    }
}

// MARK: - 值班
struct DutyView: View {
    @State private var days: [DutyDay] = []
    @State private var loading = false
    @State private var error: String?

    var body: some View {
        Group {
            if loading {
                ProgressView("加载中…").frame(maxWidth: .infinity, maxHeight: .infinity).background(OATheme.pageBG)
            } else if let error {
                EmptyHint(text: error)
            } else if days.isEmpty {
                EmptyHint(text: "近 5 天无值班排班信息")
            } else {
                List(days) { d in
                    HStack(spacing: 12) {
                        Image("zbpb_two").resizable().scaledToFit().frame(width: 30, height: 30)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(d.label)（\(d.date)）").font(.system(size: 16))
                            Text(d.note).font(.caption).foregroundStyle(OATheme.subText)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("值班详情")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async {
        loading = days.isEmpty
        do { days = try await OAService.duty() } catch { self.error = error.localizedDescription }
        loading = false
    }
}

// MARK: - 备忘录
struct MemoListView: View {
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
                EmptyHint(text: "没有相关数据")
            } else {
                List(items) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.title).font(.system(size: 16))
                        Text(item.summary).font(.caption).foregroundStyle(OATheme.subText).lineLimit(2)
                        Text(item.date).font(.caption2).foregroundStyle(OATheme.subText)
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("备忘录")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async {
        do { items = try await OAService.memos() } catch { self.error = error.localizedDescription }
        loading = false
    }
}
