import Foundation

struct SoapReply {
    let statusCode: Int
    let raw: String
    let payload: [String: Any]?

    var ok: Bool { (payload?["ResultState"] as? Bool) ?? false }
    var message: String { (payload?["ResultMessage"] as? String) ?? "" }
    var data: Any? { payload?["ResultData"] }
    var resultID: String? { payload?["ResultID"] as? String }
}

enum SoapError: LocalizedError {
    case badURL
    case transport(String)

    var errorDescription: String? {
        switch self {
        case .badURL: return "服务器地址格式不正确"
        case .transport(let m): return m
        }
    }
}

/// 复刻原版 ksoap2 的报文形态：SOAP 1.1 + http://tempuri.org/ 命名空间 + JSON 门面返回
final class SoapClient {
    static let shared = SoapClient()

    private let session: URLSession

    init() {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 20
        cfg.timeoutIntervalForResource = 40
        cfg.httpAdditionalHeaders = ["User-Agent": "ksoap2-android/2.6.0+"]
        session = URLSession(configuration: cfg)
    }

    /// - Parameter path: 登录后为 "pt/"，登录前留空
    func call(service: String,
              action: String,
              args: [(String, String)] = [],
              baseURL: String,
              path: String = "") async throws -> SoapReply {

        let base = baseURL.hasSuffix("/") ? baseURL : baseURL + "/"
        guard let url = URL(string: base + path + service + ".asmx") else {
            throw SoapError.badURL
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("text/xml;charset=utf-8", forHTTPHeaderField: "Content-Type")
        req.setValue("http://tempuri.org/\(action)", forHTTPHeaderField: "SOAPAction")
        req.httpBody = Self.envelope(action: action, args: args).data(using: .utf8)

        do {
            let (data, resp) = try await session.data(for: req)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? -1
            let text = String(data: data, encoding: .utf8) ?? ""
            return SoapReply(statusCode: code, raw: text, payload: Self.extractJSON(from: text, action: action))
        } catch {
            throw SoapError.transport(error.localizedDescription)
        }
    }

    static func envelope(action: String, args: [(String, String)]) -> String {
        let inner = args.map { name, value in
            "<\(name) i:type=\"d:string\">\(escape(value))</\(name)>"
        }.joined()

        return "<v:Envelope xmlns:i=\"http://www.w3.org/2001/XMLSchema-instance\" xmlns:d=\"http://www.w3.org/2001/XMLSchema\" xmlns:c=\"http://schemas.xmlsoap.org/soap/encoding/\" xmlns:v=\"http://schemas.xmlsoap.org/soap/envelope/\"><v:Header /><v:Body><\(action) xmlns=\"http://tempuri.org/\" id=\"o0\" c:root=\"1\">\(inner)</\(action)></v:Body></v:Envelope>"
    }

    static func extractJSON(from xml: String, action: String) -> [String: Any]? {
        let tag = "\(action)Result"
        if let start = xml.range(of: "<\(tag)>"), let end = xml.range(of: "</\(tag)>") {
            let inner = Entities.decode(String(xml[start.upperBound..<end.lowerBound]))
            if let d = inner.data(using: .utf8),
               let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] {
                return o
            }
        }
        if let d = xml.data(using: .utf8),
           let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] {
            return o
        }
        return nil
    }

    static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}

enum Entities {
    static func decode(_ s: String) -> String {
        s.replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&amp;", with: "&")
    }
}
