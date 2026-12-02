import Foundation

/// 构建时由仓库 Secret `OA_SERVER_URL` 注入；留空则使用占位线路。
/// 该文件在 CI 中会被覆盖，本地可自行填写。
enum LocalServer {
    static let defaultBaseURL = ""
}
