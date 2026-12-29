import SwiftUI
import QuickLook
import Foundation

// MARK: - 邮件详情
struct MailDetailView: View {
    @EnvironmentObject private var mailbox: MailboxState
    @State private var opened = false
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingMove = false
    @State private var moving = false
    @State private var preview: URL?
    @State private var loadingAttachments = true
    let box: OAService.MailBox
    private var move: MailMove? { MailMove(box: box) }
    let mailID: String
    let isUnread: Bool
    let replyTo: String
    let attachID: String
    let title: String
    let sender: String
    let date: String
    let content: String
    let fjCount: Int
    let onMoved: () -> Void

    @State private var atts: [OAAttachment] = []
    @State private var files: [String: URL] = [:]
    @State private var busy: String?
    @State private var error: String?

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(title)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(OATheme.text)

                    HStack(spacing: 10) {
                        Text(sender)
                            .font(.system(size: 15))
                            .foregroundStyle(OATheme.blue)
                        if !atts.isEmpty || fjCount > 0 {
                            Image(systemName: "paperclip")
                                .font(.system(size: 14))
                                .foregroundStyle(OATheme.subText)
                            Text("\(max(fjCount, atts.count))")
                                .font(.system(size: 14))
                                .foregroundStyle(OATheme.subText)
                        }
                        Spacer()
                        Text(date)
                            .font(.system(size: 13))
                            .foregroundStyle(OATheme.subText)
                    }

                    Divider()

                    if let warning = mailbox.readErrors[mailID] {
                        Button(warning) { mailbox.markRead(mailID) }
                            .font(.footnote).foregroundStyle(.red)
                    }
                    Text(content.isEmpty ? "（无正文）" : content)
                        .font(.system(size: 16))
                        .foregroundStyle(OATheme.text)
                        .fixedSize(horizontal: false, vertical: true)

                    if !atts.isEmpty {
                        VStack(spacing: 0) {
                            ForEach(atts) { att in
                                attachmentRow(att)
                                if att.id != atts.last?.id {
                                    Divider().padding(.leading, 46)
                                }
                            }
                        }
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 8))
                    }

                    if atts.isEmpty && fjCount > 0 {
                        Button {
                            Task { await loadAttachments() }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "paperclip").foregroundStyle(OATheme.blue)
                                Text("附件 \(fjCount) 个，点击重新加载")
                                    .font(.system(size: 15))
                                    .foregroundStyle(OATheme.blue)
                                Spacer()
                            }
                            .padding(12)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }

                    if let error {
                        Text(error).font(.footnote).foregroundStyle(.red)
                    }
                }
                .padding(16)
            }
            .background(OATheme.pageBG)

            HStack {
                if !replyTo.isEmpty {
                    NavigationLink {
                        ComposeMailView(initialTo: replyTo, initialSubject: title.hasPrefix("Re:") ? title : "Re: \(title)")
                    } label: {
                        bottomItem("回复", icon: "arrowshape.turn.up.left")
                    }
                    Spacer()
                }
                NavigationLink {
                    ComposeMailView(initialSubject: title.hasPrefix("Fw:") ? title : "Fw: \(title)",
                                    initialBody: content, originals: atts)
                } label: {
                    bottomItem("转发", icon: "arrowshape.turn.up.right")
                }
                .disabled(loadingAttachments)
                if let move {
                    Spacer()
                    Button { confirmingMove = true } label: {
                        if moving { ProgressView() }
                        else { bottomItem(move.title, icon: move.restores ? "arrow.uturn.backward" : "trash") }
                    }
                    .foregroundStyle(move.restores ? OATheme.blue : Color.red)
                    .disabled(mailID.isEmpty)
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 30)
            .frame(height: 56)
            .background(Color.white)
        }
        .disabled(moving)
        .navigationBarBackButtonHidden(moving)
        .quickLookPreview($preview)
        .alert("确认\(move?.title ?? "")邮件？", isPresented: $confirmingMove) {
            Button("取消", role: .cancel) {}
            if let move {
                Button(move.title, role: move.restores ? nil : .destructive) {
                    Task { await changeFolder(move) }
                }
            }
        } message: {
            Text("将《\(title)》移至「\(move?.destination ?? "")」。")
        }
        .navigationTitle("邮件信息")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !opened && isUnread { mailbox.markRead(mailID) }
            opened = true
        }
        .task { if atts.isEmpty { await loadAttachments() } }
    }

    private func changeFolder(_ operation: MailMove) async {
        guard !moving else { return }
        moving = true
        defer { moving = false }
        do {
            try await operation.perform(rowID: mailID)
            onMoved()
            dismiss()
            mailbox.didChangeMail()
        } catch {
            self.error = error.localizedDescription + "。请刷新列表核对后再操作。"
        }
    }

    private func bottomItem(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon).font(.system(size: 16))
    }

    private func attachmentRow(_ att: OAAttachment) -> some View {
        HStack(spacing: 12) {
            Text(att.ext.isEmpty ? "FILE" : att.ext.uppercased())
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 40)
                .background(Color(red: 0.35, green: 0.22, blue: 0.14), in: RoundedRectangle(cornerRadius: 5))

            Text(att.name)
                .font(.system(size: 16))
                .foregroundStyle(OATheme.text)
                .lineLimit(1)

            Spacer()

            if let url = files[att.id] {
                Button("预览") { preview = url }.font(.subheadline)
                ShareLink(item: url) {
                    Label("保存", systemImage: "square.and.arrow.up")
                        .font(.system(size: 14))
                        .foregroundStyle(OATheme.blue)
                }
            } else if busy == att.id {
                ProgressView().scaleEffect(0.8)
            } else {
                Button {
                    Task { await download(att) }
                } label: {
                    Label("下载", systemImage: "arrow.down.circle")
                        .font(.system(size: 14))
                        .foregroundStyle(OATheme.blue)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private func loadAttachments() async {
        loadingAttachments = true
        defer { loadingAttachments = false }
        do {
            var list = try await OAService.mailAttachments(mailID: attachID.isEmpty ? mailID : attachID)
            if list.isEmpty && !attachID.isEmpty && attachID != mailID {
                list = try await OAService.mailAttachments(mailID: mailID)
            }
            atts = list
        } catch { self.error = error.localizedDescription }
    }

    private func download(_ att: OAAttachment) async {
        busy = att.id
        defer { busy = nil }
        do { files[att.id] = try await OAService.downloadAttachment(att, notice: false) }
        catch { self.error = error.localizedDescription }
    }
}

// MARK: - 写邮件
struct ComposeMailView: View {
    @EnvironmentObject private var mailbox: MailboxState
    var initialTo = ""
    var initialSubject = ""
    var initialBody = ""
    var originals: [OAAttachment] = []
    @State private var remainingOriginals = [OAAttachment]()
    @State private var choosingPeople = false
    @State private var receipt: MailReceipt?

    @Environment(\.dismiss) private var dismiss
    @State private var to = ""
    @State private var subject = ""
    @State private var bodyText = ""
    @State private var asking = false
    @State private var sending = false
    @State private var error: String?
    @State private var files = [MailFile]()
    @State private var importing = false
    @State private var initialized = false
    private var recipients: String { MailProtocol.recipients(to) }

    var body: some View {
        VStack(spacing: 0) {
            row(label: "收件人：") {
                TextField("多个账号用分号分隔", text: $to)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .keyboardType(.emailAddress)
                Button { choosingPeople = true } label: {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.title2).frame(width: 44, height: 44)
                }.accessibilityLabel("选择收件人")
            }
            Divider().padding(.leading, 12)
            row(label: "主　题：") {
                TextField("", text: $subject)
            }
            Divider().padding(.leading, 12)
            MailAttachmentPicker(files: $files, importing: $importing, error: $error)
            if !remainingOriginals.isEmpty {
                Menu("添加原邮件附件（\(remainingOriginals.count)）") {
                    ForEach(remainingOriginals) { item in
                        Button(item.name) { Task { await addOriginal(item) } }
                    }
                }
                .disabled(importing)
                .font(.subheadline).padding(8)
            }
            Divider().padding(.leading, 12)
            TextEditor(text: $bodyText)
                .font(.system(size: 16))
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .scrollContentBackground(.hidden)
                .background(Color.white)

            if let error {
                Text(error).font(.footnote).foregroundStyle(.red).padding(8)
            }
        }
        .background(OATheme.pageBG)
        .disabled(sending)
        .navigationBarBackButtonHidden(sending)
        .navigationTitle("写邮件")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(sending ? "发送中…" : "发送") { asking = true }
                    .disabled(sending || importing || recipients.isEmpty)
            }
        }
        .sheet(isPresented: $choosingPeople) {
            MailRecipientPicker(current: to) { to = $0 }
        }
        .sheet(item: $receipt) { result in
            MailReceiptView(receipt: result) {
                receipt = nil
                dismiss()
            } edit: { failed in
                if let failed { to = failed }
                receipt = nil
            }
        }
        .alert("提醒", isPresented: $asking) {
            Button("否", role: .cancel) {}
            Button("是") { Task { await send() } }
        } message: {
            Text("发送给 \(recipients)，共 \(files.count) 个附件。确认发送吗？")
        }
        .onAppear {
            guard !initialized else { return }
            initialized = true
            to = initialTo
            subject = initialSubject
            bodyText = initialBody
            remainingOriginals = originals
        }
    }

    private func row<C: View>(label: String, @ViewBuilder content: () -> C) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 16))
                .foregroundStyle(OATheme.text)
                .frame(width: 78, alignment: .leading)
            content()
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 48)
        .background(Color.white)
    }

    private func addOriginal(_ item: OAAttachment) async {
        guard !importing, !sending else { return }
        importing = true
        defer { importing = false }
        error = nil
        do {
            let data = try await OAService.attachmentBytes(item, notice: false)
            let space = MailFile.limit - files.reduce(0) { $0 + $1.data.count }
            files.append(try MailFile(name: item.name, data: data, remaining: space))
            remainingOriginals.removeAll { $0.id == item.id }
        } catch { self.error = error.localizedDescription }
    }

    private func send() async {
        guard !sending, !importing, !recipients.isEmpty else { return }
        sending = true
        defer { sending = false }
        error = nil
        do {
            receipt = try await OAService.sendMail(to: recipients, subject: subject, body: bodyText, files: files)
            mailbox.didChangeMail()
        } catch {
            self.error = error.localizedDescription + "。请先核对发件箱再决定是否重发。"
        }
    }
}

// MARK: - 公文列表页
struct DocListView: View {
    let kind: DocKind
    @State private var items: [DocRecord] = []
    @State private var loading = true
    @State private var error: String?

    var body: some View {
        Group {
            if loading {
                ProgressView("加载中…").frame(maxWidth: .infinity, maxHeight: .infinity).background(OATheme.pageBG)
            } else if let error {
                EmptyHint(text: error)
            } else if items.isEmpty {
                EmptyHint(text: "没有\(kind.title)相关数据")
            } else {
                List(items) { d in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(d.title)
                            .font(.system(size: 16))
                            .foregroundStyle(OATheme.text)
                        HStack(spacing: 8) {
                            Text(d.code.isEmpty ? "无" : d.code)
                            Text(d.date)
                        }
                        .font(.system(size: 13))
                        .foregroundStyle(OATheme.subText)
                        if !d.unit.isEmpty {
                            Text(d.unit).font(.system(size: 12)).foregroundStyle(OATheme.subText)
                        }
                    }
                    .padding(.vertical, 5)
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            do { items = try await OAService.docs(kind: kind) } catch { self.error = error.localizedDescription }
            loading = false
        }
    }
}

// MARK: - 个人日记
struct DiaryView: View {
    @State private var others = false
    @State private var items: [DiaryItem] = []
    @State private var loading = true
    @State private var error: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                tab("本人日记", selected: !others) { others = false; Task { await load() } }
                tab("他人日记", selected: others) { others = true; Task { await load() } }
            }
            .frame(height: 46)
            .background(Color.white)

            Group {
                if loading {
                    ProgressView("加载中…").frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error {
                    EmptyHint(text: error)
                } else if items.isEmpty {
                    EmptyHint(text: "没有相关数据")
                } else {
                    List(items) { d in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(d.title).font(.system(size: 16))
                            if !d.content.isEmpty {
                                Text(d.content).font(.system(size: 13)).foregroundStyle(OATheme.subText).lineLimit(2)
                            }
                            HStack(spacing: 8) {
                                Text(d.person); Text(d.time)
                            }
                            .font(.system(size: 12)).foregroundStyle(OATheme.subText)
                        }
                        .padding(.vertical, 4)
                    }
                    .listStyle(.plain)
                }
            }
            .background(OATheme.pageBG)
        }
        .navigationTitle("日记列表")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func tab(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 16, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? OATheme.blue : OATheme.subText)
                Rectangle()
                    .fill(selected ? OATheme.blue : Color.clear)
                    .frame(width: 56, height: 2)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private func load() async {
        loading = true
        error = nil
        do { items = try await OAService.diary(others: others) } catch { self.error = error.localizedDescription }
        loading = false
    }
}
