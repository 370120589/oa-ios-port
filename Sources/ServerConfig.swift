import Foundation

struct ServerConfig: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let baseURL: String
}

enum AppConfig {
    static let appName = "移动办公"
    static let tenant = "福建省消防救援总队"

    /// 从原版 APK 的 com.hzec.app.oa.Config 静态字段中解出
    static let servers: [ServerConfig] = [
        ServerConfig(name: "公网主站", baseURL: "http://218.66.59.180:185/"),
        ServerConfig(name: "公网备用", baseURL: "http://59.202.23.230:185/"),
        ServerConfig(name: "内网", baseURL: "http://192.168.11.21:85/")
    ]

    /// 原版后端共 6 个 .asmx 服务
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

    /// 对应原版 40+ Activity 中的主要业务入口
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
