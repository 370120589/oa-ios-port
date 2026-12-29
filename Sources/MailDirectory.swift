import SwiftUI

struct MailRecipientPicker: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selected: [String]
    let apply: (String) -> Void

    init(current: String, apply: @escaping (String) -> Void) {
        _selected = State(initialValue: MailProtocol.recipients(current).split(separator: ";").map(String.init))
        self.apply = apply
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink("联系人") { MailPeopleView(selection: $selected) }
                    NavigationLink("单位通讯录") { MailPeopleView(organization: true, selection: $selected) }
                    NavigationLink("邮件组") { MailGroupsView(selection: $selected) }
                }
                Section("已选 \(selected.count) 人") {
                    ForEach(selected, id: \.self) { account in
                        Button {
                            selected.removeAll { $0 == account }
                        } label: {
                            HStack {
                                Text(account).foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "minus.circle").foregroundStyle(.red)
                            }
                        }
                        .accessibilityLabel("移除 \(account)")
                    }
                }
            }
            .navigationTitle("选择收件人")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button("确定（\(selected.count) 人）") {
                apply(selected.joined(separator: ";"))
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .frame(maxWidth: .infinity).padding(10).background(.bar)
        }
    }
}

struct MailGroupsView: View {
    var selection: Binding<[String]>? = nil
    @State private var groups = [MailGroup]()
    @State private var loading = true
    @State private var error: String?
    @State private var query = ""

    var body: some View {
        List {
            if loading {
                ProgressView("正在加载邮件组…")
            } else if let error {
                Button(error + "，点击重试") { Task { await load() } }
            } else if groups.isEmpty {
                Text("暂无邮件组").foregroundStyle(.secondary)
            }
            ForEach(groups.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }) { group in
                NavigationLink {
                    MailPeopleView(group: group, selection: selection)
                } label: {
                    Label(group.name.isEmpty ? "未命名组" : group.name, systemImage: "person.3")
                    Spacer()
                    if !group.count.isEmpty { Text(group.count).foregroundStyle(.secondary) }
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("邮件组")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "搜索组名")
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            groups = try await OAService.mailGroups()
            error = nil
        } catch { if !Task.isCancelled { self.error = error.localizedDescription } }
    }
}

struct MailPeopleView: View {
    var group: MailGroup? = nil
    var organization = false
    var selection: Binding<[String]>? = nil
    @State private var items = [ContactItem]()
    @State private var loading = true
    @State private var error: String?
    @State private var query = ""

    private var filtered: [ContactItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return items.filter { q.isEmpty || $0.name.localizedCaseInsensitiveContains(q)
            || $0.account.localizedCaseInsensitiveContains(q) || $0.dept.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        List {
            if loading {
                ProgressView("加载中…")
            } else if let error {
                Button(error + "，点击重试") { Task { await load() } }
            } else if filtered.isEmpty {
                Text(query.isEmpty ? "暂无可选联系人" : "未找到联系人").foregroundStyle(.secondary)
            } else if group != nil {
                if let selection {
                    Button("添加当前列表全部成员（\(filtered.count) 人）") {
                        let selected = Set(selection.wrappedValue)
                        selection.wrappedValue += filtered.map(\.account).filter { !selected.contains($0) }
                    }
                } else {
                    NavigationLink("给当前列表全部成员写信（\(filtered.count) 人）") {
                        ComposeMailView(initialTo: filtered.map(\.account).joined(separator: ";"))
                    }
                }
            }
            ForEach(filtered) { item in
                if let selection {
                    Button {
                        if selection.wrappedValue.contains(item.account) {
                            selection.wrappedValue.removeAll { $0 == item.account }
                        } else {
                            selection.wrappedValue.append(item.account)
                        }
                    } label: {
                        HStack {
                            row(item)
                            Spacer()
                            Image(systemName: selection.wrappedValue.contains(item.account) ? "checkmark.circle.fill" : "circle")
                        }
                    }
                } else {
                    NavigationLink { ComposeMailView(initialTo: item.account) } label: { row(item) }
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle(group?.name ?? (organization ? "单位通讯录" : "联系人"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "搜索姓名、账号或部门")
        .task { await load() }
        .refreshable { await load() }
    }

    private func row(_ item: ContactItem) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "person.crop.circle.fill").font(.title).foregroundStyle(OATheme.blue)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.name.isEmpty ? item.account : item.name).foregroundStyle(OATheme.text)
                Text([item.account, item.dept].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption).foregroundStyle(OATheme.subText)
            }
        }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            if organization {
                let people = try await OAService.contacts()
                var seen = Set<String>()
                items = people.filter { !$0.account.isEmpty && seen.insert($0.account).inserted }
            } else {
                items = try await OAService.mailContacts(group: group?.id)
            }
            error = nil
        } catch { if !Task.isCancelled { self.error = error.localizedDescription } }
    }
}
