import SwiftUI
import Foundation

// MARK: - 附件
struct OAAttachment: Identifiable {
    let id: String
    let name: String
    let ext: String
}

extension OAService {
    /// 邮件附件列表：GetFJList(ID = 邮件ID)
    static func mailAttachments(mailID: String) async throws -> [OAAttachment] {
        let s = SessionStore.current
        let r = try await SoapClient.shared.call(
            service: "ZXYJService",
            action: "GetFJList",
            args: ApiArgs.auth([("ID", mailID)]),
            baseURL: s.baseURL,
            path: "pt/"
        )
        return mapAttachments(r)
    }

    /// 通知通告附件列表：GetTZTGFJList(ID = 通知ID)
    static func noticeAttachments(noticeID: String) async throws -> [OAAttachment] {
        let s = SessionStore.current
        let r = try await SoapClient.shared.call(
            service: "MainService",
            action: "GetTZTGFJList",
            args: ApiArgs.auth([("ID", noticeID)]),
            baseURL: s.baseURL,
            path: "pt/"
        )
        return mapAttachments(r)
    }

    private static func mapAttachments(_ r: SoapReply) -> [OAAttachment] {
        guard let arr = r.data as? [[String: Any]] else { return [] }
        return arr.map { d in
            let name = d["filename"] as? String ?? "附件"
            let ext = (d["ext"] as? String ?? "").replacingOccurrences(of: ".", with: "")
            return OAAttachment(id: d["ID"] as? String ?? UUID().uuidString, name: name, ext: ext)
        }
    }

    /// 附件内容（base64）落盘，返回本地文件 URL
    static func downloadAttachment(_ att: OAAttachment, notice: Bool) async throws -> URL {
        let s = SessionStore.current
        let r = try await SoapClient.shared.call(
            service: notice ? "MainService" : "ZXYJService",
            action: notice ? "GetTZTGFJBase64" : "GetFJBase64",
            args: ApiArgs.auth([("FJID", att.id)]),
            baseURL: s.baseURL,
            path: "pt/"
        )
        guard let base64 = r.data as? String, let data = Data(base64Encoded: base64) else {
            throw SoapError.transport("附件内容为空")
        }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("oa-files", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent(att.name)
        try data.write(to: url)
        return url
    }

    /// 发邮件：FS_YJXX（收件人多个用 ; 分隔）
    static func sendMail(to recipients: String, subject: String, body: String, files: [MailFile]) async throws {
        let s = SessionStore.current
        let safeBody = body.replacingOccurrences(of: "]]>", with: "]]]]><![CDATA[>")
        let xml = """
        <?xml version="1.0" encoding="utf-8"?><NewDataSet><ds><ID></ID><SJRYHZH>\(SoapClient.escape(recipients))</SJRYHZH><SJRXM></SJRXM><FJRYHBM>\(SoapClient.escape(s.userID))</FJRYHBM><FJRXM>\(SoapClient.escape(s.userName))</FJRXM><FJRDW>\(SoapClient.escape(s.ssdw))</FJRDW><TITLE>\(SoapClient.escape(subject))</TITLE><TEXT><![CDATA[\(safeBody)]]></TEXT><HFID></HFID><SJID></SJID><SJBT></SJBT><SJSJ></SJSJ><FJRAcc></FJRAcc><FJRAccName></FJRAccName><HFFJRDW></HFFJRDW><DXTX>0</DXTX></ds></NewDataSet>
        """
        let r = try await SoapClient.shared.call(
            service: "ZXYJService",
            action: "FS_YJXX",
            args: ApiArgs.auth([
                ("FSXX_XML", xml),
                ("FJXX_XML", MailProtocol.attachmentXML(files))
            ]),
            baseURL: s.baseURL,
            path: "pt/"
        )
        guard r.ok else { throw SoapError.transport(r.message.isEmpty ? "发送失败" : r.message) }
    }
}

// MARK: - 公文列表
struct DocRecord: Identifiable {
    let id: String
    let title: String
    let code: String
    let date: String
    let unit: String
}

enum DocKind {
    case readReceipt     // 已阅收文 HQ_GWCL_YYSWLB
    case readSend        // 已阅发文 HQ_GWCL_YYFWLB
    case undertake       // 本人承办 HQ_GWCL_FWNGLB
    case searchReceipt   // 收文检索 HQ_GWCL_SWJSLB
    case searchSend      // 发文检索 HQ_GWCL_FWJSLB

    var title: String {
        switch self {
        case .readReceipt: return "已阅收文"
        case .readSend: return "已阅发文"
        case .undertake: return "本人承办"
        case .searchReceipt: return "收文检索"
        case .searchSend: return "发文检索"
        }
    }
}

extension OAService {
    static func docs(kind: DocKind) async throws -> [DocRecord] {
        let s = SessionStore.current
        let from = OADate.compactYearsAgo(10)
        let to = OADate.compact(Date())
        var action = ""
        var args: [(String, String)] = []
        switch kind {
        case .readReceipt:
            action = "HQ_GWCL_YYSWLB"
            args = [("UserID", s.userID), ("SWRQ_Begin", from), ("SWRQ_End", to), ("FWDW", "#"), ("BT", "")]
        case .readSend:
            action = "HQ_GWCL_YYFWLB"
            args = [("UserID", s.userID), ("FWRQ_Begin", from), ("FWRQ_End", to), ("BT", "")]
        case .undertake:
            action = "HQ_GWCL_FWNGLB"
            args = [("UserID", s.userID), ("NRLX", "Q"), ("QCRQ_Begin", from), ("QCRQ_End", to), ("SPZT", "#"), ("BT", "")]
        case .searchReceipt:
            action = "HQ_GWCL_SWJSLB"
            args = [("UserID", s.userID), ("GWQX", "  "), ("SSDW", s.ssdw), ("DWJB", "5"),
                    ("SJJG", "35005000"), ("SWRQ_Begin", from), ("SWRQ_End", to), ("FWDW", "#"), ("BT", "")]
        case .searchSend:
            action = "HQ_GWCL_FWJSLB"
            args = [("UserID", s.userID), ("GWQX", "  "), ("SSDW", s.ssdw), ("DWJB", "5"),
                    ("SJJG", "35005000"), ("SWRQ_Begin", from), ("SWRQ_End", to), ("SWDW", "#"), ("BT", "")]
        }
        args.append(("pageindex", "1"))
        args.append(("pagesize", "20"))

        let r = try await SoapClient.shared.call(
            service: "GWCLService", action: action,
            args: ApiArgs.auth(args),
            baseURL: s.baseURL, path: "pt/"
        )
        guard let arr = r.data as? [[String: Any]] else { return [] }
        return arr.map { d in
            let title = (d["Title"] as? String) ?? ""
            let code = (d["WH"] as? String) ?? ""
            let raw = (d["RDate"] as? String) ?? (d["SDate"] as? String) ?? ""
            let unit = (d["SUnit"] as? String) ?? (d["FWUnit"] as? String) ?? (d["DWName"] as? String) ?? ""
            return DocRecord(id: (d["ID"] as? String) ?? UUID().uuidString,
                             title: title, code: code,
                             date: raw.isEmpty ? "" : OADate.day(raw),
                             unit: unit)
        }
    }
}

// MARK: - 个人日记
struct DiaryItem: Identifiable {
    let id: String
    let title: String
    let content: String
    let time: String
    let person: String
}

extension OAService {
    static func diary(others: Bool) async throws -> [DiaryItem] {
        let s = SessionStore.current
        let from = OADate.compactYearsAgo(10)
        let to = OADate.compact(Date())
        let whereJSON = "{\"BT\":\"\",\"NR\":\"\",\"QT\":\"\(others ? "1" : "0")\",\"QTYHBH\":\"\",\"RJSJ1\":\"\(from)\",\"RJSJ2\":\"\(to)\",\"UserID\":\"\(s.userID)\"}"
        let r = try await SoapClient.shared.call(
            service: "GRSWWebService",
            action: "HQJGRJLB",
            args: ApiArgs.auth([("where", whereJSON), ("pageindex", "1"), ("pagesize", "20")]),
            baseURL: s.baseURL,
            path: "pt/"
        )
        guard let arr = r.data as? [[String: Any]] else { return [] }
        return arr.map { d in
            let title = (d["BT"] as? String) ?? (d["Title"] as? String) ?? "无标题"
            let content = (d["NR"] as? String) ?? ""
            let raw = (d["RJSJ"] as? String) ?? (d["AddTime"] as? String) ?? ""
            return DiaryItem(id: (d["ID"] as? String) ?? UUID().uuidString,
                             title: title, content: content,
                             time: raw.isEmpty ? "" : OADate.day(raw),
                             person: (d["XM"] as? String) ?? (d["AddAccName"] as? String) ?? "")
        }
    }

    /// 邮件联系人（原版「联系人」「邮件组」共用的取数）
    static func mailContacts() async throws -> [ContactItem] {
        let s = SessionStore.current
        let r = try await SoapClient.shared.call(
            service: "ZXYJService",
            action: "Getbrlxr",
            args: ApiArgs.auth([("UserID", s.userID)]),
            baseURL: s.baseURL,
            path: "pt/"
        )
        guard let arr = r.data as? [[String: Any]] else { return [] }
        return arr.map {
            ContactItem(id: ($0["YHBH"] as? String) ?? UUID().uuidString,
                        name: ($0["XM"] as? String) ?? "",
                        account: ($0["YHZH"] as? String) ?? "",
                        phone: ($0["SJHM"] as? String) ?? "",
                        dept: ($0["JGMC"] as? String) ?? "")
        }
    }
}
