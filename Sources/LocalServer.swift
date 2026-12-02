import Foundation

/// 构建时由仓库 Secret 注入；仓库内始终为空，不泄露内网地址与应用凭据。
enum LocalServer {
    static let defaultBaseURL = ""
    static let appAccount = ""
    static let appPassword = ""
}
