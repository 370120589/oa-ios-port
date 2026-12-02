import Foundation

struct ServerConfig: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let baseURL: String
}

enum AppConfig {
    static let appName = "消防移动办公"
    static let tenant = "应急管理部消防救援局"

    static let fallbackServers: [ServerConfig] = [
        ServerConfig(name: "主站", baseURL: "https://oa.example.com/"),
        ServerConfig(name: "内网", baseURL: "http://10.0.0.1:85/")
    ]

    static var servers: [ServerConfig] {
        LocalServer.defaultBaseURL.isEmpty
            ? fallbackServers
            : [ServerConfig(name: "单位服务器", baseURL: LocalServer.defaultBaseURL)]
    }

    static let services = [
        "MainService",
        "GWCLService",
        "GRSWWebService",
        "CrglService",
        "ZXYJService",
        "YJBBService"
    ]

    struct Module: Identifiable, Hashable {
        let id = UUID()
        let title: String
        let subtitle: String
        let service: String
        let symbol: String
    }

    static let modules: [Module] = [
        .init(title: "待办事项", subtitle: "DbxxlistActivity", service: "MainService", symbol: "tray.full"),
        .init(title: "公文处理", subtitle: "Gwcl*Activity", service: "GWCLService", symbol: "doc.text"),
        .init(title: "在线用印", subtitle: "Zxyj*Activity", service: "ZXYJService", symbol: "seal"),
        .init(title: "通知公告", subtitle: "TztglistActivity", service: "MainService", symbol: "megaphone"),
        .init(title: "组织架构", subtitle: "TreeJgxxActivity", service: "GRSWWebService", symbol: "person.3"),
        .init(title: "车辆管理", subtitle: "Crgl*Activity", service: "CrglService", symbol: "car"),
        .init(title: "文件管理", subtitle: "FileManagerActivity", service: "MainService", symbol: "folder"),
        .init(title: "我的", subtitle: "个人中心", service: "MainService", symbol: "person.crop.circle")
    ]
}
