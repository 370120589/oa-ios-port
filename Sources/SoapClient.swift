import Foundation

struct SoapResponse {
    let statusCode: Int
    let body: String

    /// 原版后端虽然挂在 .asmx 上，实际返回 JSON 门面体
    var json: [String: Any]? {
        guard let data = body.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        return obj
    }

    var summary: String {
        if let j = json {
            let ok = j["ResultState"] as? Bool ?? false
            let msg = j["ResultMessage"] as? String ?? ""
            return "\(ok ? "成功" : "失败") · \(msg)"
        }
        return "HTTP \(statusCode) · \(body.count) 字节"
    }
}

enum SoapError: LocalizedError {
    case invalidBaseURL
    case transport(String)

    var errorDescription: String? {
        switch self {
        case .invalidBaseURL: return "服务器地址无效"
        case .transport(let m): return m
        }
    }
}

final class SoapClient {
    static let shared = SoapClient()

    private let session: URLSession

    init() {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 15
        cfg.timeoutIntervalForResource = 30
        cfg.httpAdditionalHeaders = ["User-Agent": "OAOffice-iOS/1.0 (com.hzec.app.oa.ios)"]
        session = URLSession(configuration: cfg)
    }

    /// - Parameters:
    ///   - service: MainService / GWCLService / GRSWWebService / CrglService / ZXYJService / YJBBService
    ///   - action: SOAP 方法名，留空则发送空 Body 探测连通性
    func call(service: String,
              action: String = "",
              params: [String: String] = [:],
              baseURL: String) async throws -> SoapResponse {

        let base = baseURL.hasSuffix("/") ? baseURL : baseURL + "/"
        guard let url = URL(string: base + service + ".asmx") else {
            throw SoapError.invalidBaseURL
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("text/xml; charset=utf-8", forHTTPHeaderField: "Content-Type")
        req.setValue("\"http://tempuri.org/\(action)\"", forHTTPHeaderField: "SOAPAction")
        req.httpBody = Self.envelope(action: action, params: params).data(using: .utf8)

        do {
            let (data, resp) = try await session.data(for: req)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? -1
            let text = String(data: data, encoding: .utf8) ?? ""
            return SoapResponse(statusCode: code, body: text)
        } catch {
            throw SoapError.transport(error.localizedDescription)
        }
    }

    static func envelope(action: String, params: [String: String]) -> String {
        let inner: String
        if action.isEmpty {
            inner = ""
        } else {
            let args = params.keys.sorted().map { key in
                "<\(key)>\(escape(params[key] ?? ""))</\(key)>"
            }.joined()
            inner = "<\(action) xmlns=\"http://tempuri.org/\">\(args)</\(action)>"
        }

        return """
        <?xml version="1.0" encoding="utf-8"?>
        <soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
        <soap:Body>\(inner)</soap:Body>
        </soap:Envelope>
        """
    }

    static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}

