import Foundation

func reply(_ data: Any, ok: Bool = true) -> SoapReply {
    SoapReply(statusCode: 200, raw: "", payload: ["ResultState": ok, "ResultData": data])
}
let a = try MailFile(name: "测试&1.PDF", data: Data([0,1,2,255]), remaining: 4)
let b = try MailFile(name: "a.txt", data: Data("hello".utf8), remaining: 5)
let xml = MailProtocol.attachmentXML([a,b])
assert(MailProtocol.attachmentXML([]).isEmpty)
assert(xml.components(separatedBy: "<ds>").count == 3)
assert(xml.contains("<FileName>测试&amp;1.PDF</FileName>"))
assert(xml.contains("<FileExtension>pdf</FileExtension>"))
assert(xml.contains("<ZF>0</ZF><Base64><![CDATA[AAEC/w==]]></Base64>"))
assert(xml.contains("<![CDATA[aGVsbG8=]]>"))
let soap = SoapClient.envelope(action: "FS_YJXX", args: [("FJXX_XML", xml)])
let envelope = try XMLDocument(xmlString: soap)
let decoded = try envelope.nodes(forXPath: "//*[local-name()='FJXX_XML']").first!.stringValue!
let payload = try XMLDocument(xmlString: decoded)
let names = try payload.nodes(forXPath: "//ds/FileName").map { $0.stringValue! }
assert(names == [a.name,b.name])
assert((try? MailFile(name: "empty", data: Data(), remaining: 10)) == nil)
assert((try? MailFile(name: "large", data: a.data, remaining: 3)) == nil)
assert(MailProtocol.recipients(" a； b，a;") == "a;b")
assert((try? MailProtocol.count(reply(389))) == 389)
assert((try? MailProtocol.count(reply(" 0 "))) == 0)
assert((try? MailProtocol.count(reply(9, ok: false))) == nil)
assert((try? MailProtocol.count(reply(-1))) == nil)
assert(MailProtocol.isUnread("0", box: .inbox))
assert(MailProtocol.isUnread(0, box: .inbox))
assert(MailProtocol.isUnread(nil, box: .unread))
assert(!MailProtocol.isUnread("1", box: .inbox))
assert(!MailProtocol.isUnread("0", box: .sent))
assert(!MailProtocol.isUnread(nil, box: .inbox))
let args = MailProtocol.readArgs(id: "row", session: UserSession(userID: "uid", userName: "name"))
assert(args.map { $0.0 } == ["YJID", "UserID", "UserName"])
assert(args.map { $0.1 } == ["row", "uid", "name"])

let session = UserSession(userID: "uid", userName: "Tester")
let moves: [(OAService.MailBox, String, String)] = [
    (.inbox, "SC_Yjxx", "YJID"), (.unread, "SC_Yjxx", "YJID"),
    (.sent, "SC_Fajxx", "ID"), (.deletedInbox, "HY_Yjxx", "YJID"),
    (.deletedSent, "HY_Fajxx", "ID")
]
for (box, action, idKey) in moves {
    let move = MailMove(box: box)!
    let fields = try move.parameters(rowID: "row", session: session)
    assert(move.action == action)
    assert(fields.map { $0.0 } == [idKey, "UserID", "UserName", "IP"])
    assert(fields.map { $0.1 } == ["row", "uid", "Tester", ""])
    assert((try? move.parameters(rowID: "", session: session)) == nil)
    assert((try? move.parameters(rowID: "row", session: UserSession())) == nil)
}
assert(MailMove(box: .draft) == nil)
let okRow = ["YHZH": "aa", "FSQK": "0", "XM": "A"]
let badRow = ["YHZH": "bb", "FSQK": "1", "QKMS": "账号无效"]
let good = try MailReceipt(reply([okRow]), recipients: "aa")
assert(good.allSucceeded && good.retryAccounts == nil)
let partial = try MailReceipt(reply([okRow, badRow]), recipients: "aa；bb")
assert(!partial.allSucceeded && partial.retryAccounts == "bb" && partial.confirmed == ["aa"])
assert(partial.entries.last?.status == "账号无效")
let unknown = try MailReceipt(reply([okRow]), recipients: "aa;bb")
assert(!unknown.allSucceeded && unknown.retryAccounts == nil && unknown.unconfirmed == ["bb"])
let missing = try MailReceipt(reply([]), recipients: "aa")
assert(!missing.allSucceeded && missing.retryAccounts == nil)
assert((try? MailReceipt(reply([okRow], ok: false), recipients: "aa")) == nil)
let groups = MailGroup.parse([["ID": 42, "Name": "组", "Count": 2], ["ID": "42"], ["ID": ""]])
assert(groups.count == 1 && groups[0].name == "组" && groups[0].count == "2")
let members = OAService.mailMembers([["Name": "甲", "YHZH": "aa"], ["YHZH": "aa"], ["Name": "空"], ["XM": "乙", "Acc": "bb"]])
assert(members.map(\.account) == ["aa","bb"])
print("Mail checks passed")
