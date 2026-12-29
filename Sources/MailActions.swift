import Foundation

enum MailMove: CaseIterable {
    case deleteReceived, deleteSent, restoreReceived, restoreSent

    init?(box: OAService.MailBox) {
        switch box {
        case .inbox, .unread: self = .deleteReceived
        case .sent: self = .deleteSent
        case .deletedInbox: self = .restoreReceived
        case .deletedSent: self = .restoreSent
        case .draft: return nil
        }
    }

    var restores: Bool { self == .restoreReceived || self == .restoreSent }
    var title: String { restores ? "恢复" : "删除" }
    var destination: String {
        switch self {
        case .deleteReceived: return "已删除收件"
        case .deleteSent: return "已删除发件"
        case .restoreReceived: return "收件箱"
        case .restoreSent: return "发件箱"
        }
    }

    var action: String {
        switch self {
        case .deleteReceived: return "SC_Yjxx"
        case .deleteSent: return "SC_Fajxx"
        case .restoreReceived: return "HY_Yjxx"
        case .restoreSent: return "HY_Fajxx"
        }
    }

    func parameters(rowID: String, session: UserSession) throws -> [(String, String)] {
        guard session.isAlive, !rowID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw SoapError.transport("邮件或账号信息不完整，请刷新列表")
        }
        let received = self == .deleteReceived || self == .restoreReceived
        return [(received ? "YJID" : "ID", rowID), ("UserID", session.userID),
                ("UserName", session.userName), ("IP", "")]
    }

    func perform(rowID: String) async throws {
        let s = SessionStore.current
        let args = try parameters(rowID: rowID, session: s)
        let reply = try await SoapClient.shared.call(service: "ZXYJService", action: action,
            args: ApiArgs.auth(args), baseURL: s.baseURL, path: "pt/")
        guard reply.ok else {
            throw SoapError.transport(reply.message.isEmpty ? "未确认\(title)结果，请刷新列表核对" : reply.message)
        }
    }
}

private func field(_ row: [String: Any], _ keys: String...) -> String {
    for key in keys {
        if let text = row[key] as? String {
            let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty { return value }
        }
        if let n = row[key] as? NSNumber { return n.stringValue }
    }
    return ""
}

struct MailReceipt: Identifiable {
    struct Entry: Identifiable {
        let id = UUID()
        let account: String
        let name: String
        let code: String
        let reason: String
        var succeeded: Bool { code == "0" }
        var status: String {
            switch code {
            case "0": return "发送成功"
            case "1", "2": return reason.isEmpty ? "未发送成功" : reason
            default: return "未确认，请核对发件箱"
            }
        }
    }
    let id = UUID()
    let entries: [Entry]
    let message: String
    let requested: Set<String>
    var confirmed: Set<String> {
        Set(entries.filter(\.succeeded).map(\.account)).intersection(requested)
    }
    var unconfirmed: [String] {
        let reported = Set(entries.map(\.account))
        return requested.subtracting(reported).sorted()
    }
    var allSucceeded: Bool {
        !requested.isEmpty && confirmed == requested && entries.allSatisfy(\.succeeded)
    }
    var retryAccounts: String? {
        guard unconfirmed.isEmpty, !entries.isEmpty,
              entries.allSatisfy({ requested.contains($0.account) && ["0", "1", "2"].contains($0.code) }) else { return nil }
        let failed = requested.subtracting(confirmed)
        return failed.isEmpty ? nil : failed.sorted().joined(separator: ";")
    }

    init(_ r: SoapReply, recipients: String) throws {
        guard r.ok else {
            throw SoapError.transport(r.message.isEmpty ? "发送结果未确认，请先核对发件箱" : r.message)
        }
        message = r.message
        requested = Set(MailProtocol.recipients(recipients).split(separator: ";").map(String.init))
        entries = (r.data as? [[String: Any]] ?? []).map {
            Entry(account: field($0, "YHZH"), name: field($0, "XM"),
                  code: field($0, "FSQK"), reason: field($0, "QKMS"))
        }
    }
}

struct MailGroup: Identifiable {
    let id: String
    let name: String
    let count: String

    static func parse(_ rows: [[String: Any]]) -> [MailGroup] {
        var seen = Set<String>()
        return rows.compactMap {
            let id = field($0, "ID", "Groupid")
            guard !id.isEmpty, seen.insert(id).inserted else { return nil }
            return MailGroup(id: id, name: field($0, "Name", "CYMZ"), count: field($0, "Count"))
        }
    }
}

extension OAService {
    private static func directoryRows(_ action: String, group: String? = nil) async throws -> [[String: Any]] {
        let s = SessionStore.current
        let arg = group.map { ("Groupid", $0) } ?? ("UserID", s.userID)
        let r = try await SoapClient.shared.call(service: "ZXYJService", action: action,
            args: ApiArgs.auth([arg]), baseURL: s.baseURL, path: "pt/")
        guard r.ok, let rows = r.data as? [[String: Any]] else {
            throw SoapError.transport(r.message.isEmpty ? "无法读取邮件通讯录" : r.message)
        }
        return rows
    }

    static func mailGroups() async throws -> [MailGroup] {
        let rows = try await directoryRows("GetZxyjYjz")
        return MailGroup.parse(rows)
    }

    static func mailContacts(group: String? = nil) async throws -> [ContactItem] {
        let rows = try await directoryRows(group == nil ? "Getbrlxr" : "HQZxyjYJZCY", group: group)
        return mailMembers(rows)
    }

    static func mailMembers(_ rows: [[String: Any]]) -> [ContactItem] {
        var seen = Set<String>()
        return rows.compactMap {
            let account = field($0, "YHZH", "Acc", "YXZH")
            guard !account.isEmpty, seen.insert(account).inserted else { return nil }
            return ContactItem(id: account, name: field($0, "XM", "Name", "CYMZ"), account: account,
                               phone: field($0, "SJHM"), dept: field($0, "JGMC", "DWMC"))
        }
    }
}
