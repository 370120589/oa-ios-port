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

    @State private var atts: [OAAttachment] = []
    @State private var files: [String: URL] = [:]
    @State private var busy: String?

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
                if !atts.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(atts) { att in
                            HStack(spacing: 10) {
                                Text(att.ext.isEmpty ? "FILE" : att.ext.uppercased())
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 38)
                                    .background(Color(red: 0.35, green: 0.22, blue: 0.14), in: RoundedRectangle(cornerRadius: 5))
                                Text(att.name).font(.system(size: 15)).lineLimit(1)
                                Spacer()
                                if let url = files[att.id] {
                                    ShareLink(item: url) {
                                        Label("保存", systemImage: "square.and.arrow.up")
                                            .font(.system(size: 13))
                                            .foregroundStyle(OATheme.blue)
                                    }
                                } else if busy == att.id {
                                    ProgressView().scaleEffect(0.8)
                                } else {
                                    Button {
                                        Task { await download(att) }
                                    } label: {
                                        Label("下载", systemImage: "arrow.down.circle")
                                            .font(.system(size: 13))
                                            .foregroundStyle(OATheme.blue)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 9)
                            Divider()
                        }
                    }
                    .padding(.horizontal, 12)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 10))
                }
            }
            .padding(16)
        }
        .background(OATheme.pageBG)
        .navigationTitle("通告信息")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            atts = (try? await OAService.noticeAttachments(noticeID: item.id)) ?? []
        }
    }

    private func download(_ att: OAAttachment) async {
        busy = att.id
        defer { busy = nil }
        if let url = try? await OAService.downloadAttachment(att, notice: true) {
            files[att.id] = url
        }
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
    @EnvironmentObject private var mailbox: MailboxState
    @State private var search = ""
    @State private var subject = ""
    @State private var page = 0
    @State private var hasMore = false
    @State private var generation = 0
    private let pageSize = 20
    let box: OAService.MailBox
    let title: String

    @State private var items: [MailItem] = []
    @State private var loading = false
    @State private var error: String?

    var body: some View {
        Group {
            if loading && items.isEmpty {
                ProgressView("加载中…")
            } else {
                List {
                    if let error {
                        Button(error + "，点击重试") { Task { await load() } }
                    } else if items.isEmpty {
                        Text("没有相关数据").foregroundStyle(.secondary)
                    }
                    ForEach(items) { item in
                        NavigationLink(value: item) {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(alignment: .top) {
                                    if item.isUnread {
                                        Circle().fill(OATheme.blue).frame(width: 8, height: 8)
                                            .padding(.top, 6).accessibilityLabel("未读")
                                    }
                                    Text(item.title)
                                        .font(.system(size: 16, weight: item.isUnread ? .semibold : .regular))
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
                                    Text(OADate.shortDay(item.date))
                                }
                                .font(.caption2)
                                .foregroundStyle(OATheme.subText)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    if hasMore {
                        Button(loading ? "加载中…" : "加载更多") { Task { await load(more: true) } }
                            .disabled(loading)
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: MailItem.self) { item in
            MailDetailView(box: box, mailID: item.id, isUnread: item.isUnread,
                           replyTo: box == .sent || box == .deletedSent || box == .draft ? "" : item.account,
                           attachID: item.attachID, title: item.title, sender: item.who,
                           date: item.date, content: item.body, fjCount: item.fjCount) {
                items.removeAll { $0.id == item.id }
            }
        }
        .searchable(text: $search, prompt: "搜索邮件主题")
        .onSubmit(of: .search) { applySearch() }
        .onChange(of: search) { if $0.isEmpty { applySearch() } }
        .task(id: mailbox.revision) { await load() }
        .refreshable {
            await load()
            await mailbox.refresh()
        }
    }

    private func applySearch() {
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard term != subject else { return }
        subject = term
        page = 0
        items = []
        hasMore = false
        Task { await load() }
    }

    private func load(more: Bool = false) async {
        generation += 1
        let request = generation
        let next = more ? page + 1 : 1
        // 返回多页列表时保留已打开的范围。
        let size = more ? pageSize : max(1, page) * pageSize
        loading = true
        defer { if request == generation { loading = false } }
        do {
            let rows = try await OAService.mail(box: box, page: next, size: size, subject: subject)
            guard request == generation, !Task.isCancelled else { return }
            var ids = Set<String>()
            items = ((more ? items : []) + rows).filter { ids.insert($0.id).inserted }
            page = more ? next : size / pageSize
            hasMore = rows.count == size
            error = nil
        } catch {
            if request == generation && !Task.isCancelled { self.error = error.localizedDescription }
        }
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
