import Foundation

struct MailFile: Identifiable {
    static let limit = 10 * 1024 * 1024
    let id = UUID()
    let name: String
    let data: Data

    init(name: String, data: Data, remaining: Int) throws {
        guard !data.isEmpty else { throw SoapError.transport("文件为空，无法添加 \(name)") }
        guard data.count <= remaining else { throw SoapError.transport("附件合计最多 10 MB，请选择较小的文件") }
        self.name = name
        self.data = data
    }

    // 在系统文件选择器授权期间读取，发信时无需再次访问原路径。
    static func read(_ urls: [URL], remaining: Int) async throws -> [MailFile] {
        var space = remaining
        return try urls.map { url in
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            let file = try FileHandle(forReadingFrom: url)
            defer { try? file.close() }
            var data = Data()
            while let chunk = try file.read(upToCount: min(256 * 1024, space - data.count + 1)), !chunk.isEmpty {
                data.append(chunk)
                guard data.count <= space else { throw SoapError.transport("附件合计最多 10 MB，请选择较小的文件") }
            }
            let item = try MailFile(name: url.lastPathComponent, data: data, remaining: space)
            space -= data.count
            return item
        }
    }
}

enum MailProtocol {
    static func recipients(_ input: String) -> String {
        var seen = Set<String>()
        return input.components(separatedBy: CharacterSet(charactersIn: ";；，,\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
            .joined(separator: ";")
    }

    static func attachmentXML(_ files: [MailFile]) -> String {
        guard !files.isEmpty else { return "" }
        var xml = "<?xml version=\"1.0\" encoding=\"utf-8\"?><NewDataSet>"
        for file in files {
            let ext = (file.name as NSString).pathExtension.lowercased()
            xml += "<ds><FileName>\(SoapClient.escape(file.name))</FileName><FilePath></FilePath>"
            xml += "<FileExtension>\(SoapClient.escape(ext))</FileExtension><ContentLength></ContentLength>"
            xml += "<ZF>0</ZF><Base64><![CDATA["
            xml += file.data.base64EncodedString()
            xml += "]]></Base64><MIME></MIME></ds>"
        }
        return xml + "</NewDataSet>"
    }

    static func count(_ reply: SoapReply) throws -> Int {
        guard reply.ok, let value = reply.data,
              let n = Int(String(describing: value).trimmingCharacters(in: .whitespacesAndNewlines)), n >= 0
        else { throw SoapError.transport("未读数更新失败") }
        return n
    }

    static func isUnread(_ state: Any?, box: OAService.MailBox) -> Bool {
        if box == .unread { return true }
        guard box == .inbox || box == .deletedInbox else { return false }
        return (state as? String) == "0" || (state as? Int) == 0
    }

    static func readArgs(id: String, session: UserSession) -> [(String, String)] {
        [("YJID", id), ("UserID", session.userID), ("UserName", session.userName)]
    }
}
