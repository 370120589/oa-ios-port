import Foundation

struct UserSession: Codable {
    var userID = ""
    var zhid = ""
    var ssdw = ""
    var userName = ""
    var orgName = ""
    var unitCode = ""
    var baseURL = ""

    var isAlive: Bool { !userID.isEmpty }
}

enum SessionStore {
    private static let key = "oa.userSession"

    static var current: UserSession {
        get {
            guard let d = UserDefaults.standard.data(forKey: key),
                  let s = try? JSONDecoder().decode(UserSession.self, from: d)
            else { return UserSession() }
            return s
        }
        set {
            if let d = try? JSONEncoder().encode(newValue) {
                UserDefaults.standard.set(d, forKey: key)
            }
        }
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

/// 通用接口参数：原版每个业务方法都带 ACCOUNT / PASSWORD 两个应用凭据
enum ApiArgs {
    static func auth(_ extra: [(String, String)] = []) -> [(String, String)] {
        var all = extra
        all.append(("ACCOUNT", LocalServer.appAccount))
        all.append(("PASSWORD", LocalServer.appPassword))
        return all
    }

    static func user(_ extra: [(String, String)] = [], includeAccess: Bool = false) -> [(String, String)] {
        let s = SessionStore.current
        var all: [(String, String)] = []
        if includeAccess { all.append(("UserAccess", "syslogin,")) }
        all.append(contentsOf: extra)
        all.append(("ZHID", s.zhid))
        all.append(("UserID", s.userID))
        all.append(("SSDW", s.ssdw))
        all.append(("ACCOUNT", LocalServer.appAccount))
        all.append(("PASSWORD", LocalServer.appPassword))
        return all
    }
}
