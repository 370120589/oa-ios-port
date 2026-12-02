import Foundation

/// 与原版一致的日期格式：2026-12-2（不补零）
enum OADate {
    static func compact(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-M-d"
        return f.string(from: date)
    }

    static func compactYearsAgo(_ n: Int, from date: Date = Date()) -> String {
        let cal = Calendar.current
        let d = cal.date(byAdding: .year, value: -n, to: date) ?? date
        return compact(d)
    }

    /// 把 "2022-05-11 00:00:00" 变成 "2022-05-11"
    static func day(_ raw: String) -> String {
        guard let space = raw.firstIndex(of: " ") else { return raw }
        return String(raw[..<space])
    }

    static func shortDay(_ raw: String) -> String {
        let full = day(raw)
        let parts = full.split(separator: "-")
        if parts.count == 3 { return "\(parts[1])-\(parts[2])" }
        return full
    }
}

struct NoticeItem: Identifiable {
    let id: String
    let title: String
    let dept: String
    let date: String
    let signer: String
    let handler: String
}

struct MailItem: Identifiable {
    let id: String
    let title: String
    let summary: String
    let who: String
    let date: String
    let fjCount: Int
    var account: String = ""
    var body: String = ""
    var attachID: String = ""
}

struct ContactItem: Identifiable {
    let id: String
    let name: String
    let account: String
    let phone: String
    let dept: String
}

struct DutyDay: Identifiable {
    let id: String
    let date: String
    let label: String
    let note: String
}

enum OAService {
    private static func str(_ d: [String: Any], _ keys: [String]) -> String {
        for k in keys {
            if let v = d[k] as? String, !v.isEmpty { return v }
        }
        return ""
    }

    private static func int(_ d: [String: Any], _ key: String) -> Int {
        if let v = d[key] as? Int { return v }
        if let s = d[key] as? String, let v = Int(s) { return v }
        return 0
    }

    // MARK: 通知通告
    static func notices(page: Int = 1, size: Int = 20) async throws -> [NoticeItem] {
        let s = SessionStore.current
        let r = try await SoapClient.shared.call(
            service: "MainService",
            action: "GetTZTGPageList",
            args: ApiArgs.auth([
                ("SSDW", s.ssdw),
                ("BT", ""),
                ("TB_Sta", OADate.compactYearsAgo(10)),
                ("TB_End", OADate.compact(Date())),
                ("pageindex", "\(page)"),
                ("pagesize", "\(size)"),
                ("UserID", s.userID)
            ]),
            baseURL: s.baseURL,
            path: "pt/"
        )
        guard let arr = r.data as? [[String: Any]] else { return [] }
        return arr.map {
            NoticeItem(
                id: str($0, ["ID"]),
                title: str($0, ["BT"]),
                dept: str($0, ["DWMC"]),
                date: OADate.day(str($0, ["FBRQ"])),
                signer: str($0, ["QFR"]),
                handler: str($0, ["CBR"])
            )
        }
    }

    // MARK: 邮件
    enum MailBox {
        case unread         // 未阅件
        case inbox          // 收件箱
        case draft          // 草稿箱
        case sent           // 发件箱
        case deletedInbox   // 已删收件
        case deletedSent    // 已删发件
    }

    static func mail(box: MailBox, page: Int = 1, size: Int = 20) async throws -> [MailItem] {
        let s = SessionStore.current
        switch box {
        case .sent, .deletedSent:
            let r = try await SoapClient.shared.call(
                service: "ZXYJService",
                action: "Get_ZXYJ_FJLB",
                args: ApiArgs.auth([
                    ("BoxIDorINSql", box == .sent ? "" : "3"),
                    ("UserID", s.userID),
                    ("Begin", OADate.compactYearsAgo(10)),
                    ("End", OADate.compact(Date())),
                    ("SJR", ""),
                    ("BT", ""),
                    ("pageindex", "\(page)"),
                    ("pagesize", "\(size)")
                ]),
                baseURL: s.baseURL,
                path: "pt/"
            )
            guard let arr = r.data as? [[String: Any]] else { return [] }
            return arr.map {
                MailItem(
                    id: str($0, ["ID"]),
                    title: str($0, ["Title"]),
                    summary: str($0, ["Text"]),
                    who: str($0, ["Reader"]),
                    date: str($0, ["Sdate"]),
                    fjCount: int($0, "FjCount"),
                    account: str($0, ["Sacc"]),
                    body: str($0, ["Text"]),
                    attachID: str($0, ["ID"])
                )
            }
        default:
            var extra: [(String, String)] = [
                ("BT", ""),
                ("UserID", s.userID),
                ("SJR", ""),
                ("pageindex", "\(page)"),
                ("pagesize", "\(size)")
            ]
            switch box {
            case .unread:
                extra.insert(("state", "0"), at: 0)
                extra.insert(("BoxIDorINSql", ""), at: 1)
                extra.insert(("Begin", ""), at: 2)
                extra.insert(("End", ""), at: 3)
            case .deletedInbox:
                extra.insert(("state", ""), at: 0)
                extra.insert(("BoxIDorINSql", "3"), at: 1)
                extra.insert(("Begin", OADate.compactYearsAgo(10)), at: 2)
                extra.insert(("End", OADate.compact(Date())), at: 3)
            case .draft:
                extra.insert(("BoxIDorINSql", "1"), at: 0)
                extra.insert(("Begin", OADate.compactYearsAgo(10)), at: 1)
                extra.insert(("End", OADate.compact(Date())), at: 2)
            default:
                extra.insert(("state", ""), at: 0)
                extra.insert(("BoxIDorINSql", ""), at: 1)
                extra.insert(("Begin", OADate.compactYearsAgo(10)), at: 2)
                extra.insert(("End", OADate.compact(Date())), at: 3)
            }
            let r = try await SoapClient.shared.call(
                service: "ZXYJService",
                action: "Get_ZXYJ_SJLB",
                args: ApiArgs.auth(extra),
                baseURL: s.baseURL,
                path: "pt/"
            )
            guard let arr = r.data as? [[String: Any]] else { return [] }
            return arr.map {
                MailItem(
                    id: str($0, ["ID"]),
                    title: str($0, ["Title"]),
                    summary: str($0, ["Text"]),
                    who: str($0, ["Sender"]).isEmpty ? str($0, ["Reader"]) : str($0, ["Sender"]),
                    date: str($0, ["Sdate"]).isEmpty ? str($0, ["Sdate"]) : str($0, ["Sdate"]),
                    fjCount: int($0, "FjCount"),
                    account: str($0, ["Sacc"]).isEmpty ? str($0, ["Racc"]) : str($0, ["Sacc"]),
                    body: str($0, ["Text"]),
                    attachID: str($0, ["Sendid"]).isEmpty ? str($0, ["ID"]) : str($0, ["Sendid"])
                )
            }
        }
    }

    // MARK: 通讯录
    static func contacts() async throws -> [ContactItem] {
        let s = SessionStore.current
        let r = try await SoapClient.shared.call(
            service: "ZXYJService",
            action: "GetTXL",
            args: ApiArgs.auth([
                ("SSDW", s.ssdw),
                ("JGJD", "01000000|35000000|35005000|\(s.ssdw)"),
                ("JGJB", "5"),
                ("ZongOrZHI", s.ssdw),
                ("Da", ""),
                ("Zhong", ""),
                ("XMORZH", "")
            ]),
            baseURL: s.baseURL,
            path: "pt/"
        )
        guard let arr = r.data as? [[String: Any]] else { return [] }
        return arr.map {
            ContactItem(
                id: str($0, ["YHBH"]),
                name: str($0, ["XM"]),
                account: str($0, ["YHZH"]),
                phone: str($0, ["SJHM"]),
                dept: str($0, ["JGJC"]).isEmpty ? str($0, ["JGMC"]) : str($0, ["JGJC"])
            )
        }
    }

    // MARK: 值班（近 5 天）
    static func duty() async throws -> [DutyDay] {
        let s = SessionStore.current
        let r = try await SoapClient.shared.call(
            service: "ZXYJService",
            action: "HQ_ZBPBXX_5Day",
            args: ApiArgs.auth([("SSDW", s.ssdw)]),
            baseURL: s.baseURL,
            path: "pt/"
        )
        guard let arr = r.data as? [[String: Any]] else { return [] }
        return arr.map {
            let note = str($0, ["ChgAccName"])
            return DutyDay(
                id: str($0, ["ID"]),
                date: OADate.day(str($0, ["ZBRQ"])),
                label: str($0, ["AddAccName"]),
                note: note.isEmpty ? "暂无值班信息" : note
            )
        }
    }

    // MARK: 备忘录
    static func memos() async throws -> [MailItem] {
        let s = SessionStore.current
        let r = try await SoapClient.shared.call(
            service: "MainService",
            action: "GetBWLPageList",
            args: ApiArgs.auth([
                ("UserID", s.userID),
                ("ZT", ""),
                ("NR", ""),
                ("TB_Sta", OADate.compactYearsAgo(1)),
                ("TB_End", OADate.compact(Date())),
                ("pageindex", "1"),
                ("pagesize", "20")
            ]),
            baseURL: s.baseURL,
            path: "pt/"
        )
        guard let arr = r.data as? [[String: Any]] else { return [] }
        return arr.map {
            MailItem(
                id: str($0, ["ID"]),
                title: str($0, ["BT"]).isEmpty ? str($0, ["NR"]) : str($0, ["BT"]),
                summary: str($0, ["NR"]),
                who: str($0, ["AddAccName"]),
                date: str($0, ["AddTime"]),
                fjCount: 0
            )
        }
    }
}
