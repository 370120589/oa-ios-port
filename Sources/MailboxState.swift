import SwiftUI

@MainActor
final class MailboxState: ObservableObject {
    @Published private(set) var count = 0
    @Published private(set) var refreshFailed = false
    @Published private(set) var revision = 0
    @Published private(set) var readErrors: [String: String] = [:]
    private var pending = Set<String>()
    private var generation = 0

    func refresh() async {
        generation += 1
        let request = generation
        let s = SessionStore.current
        guard s.isAlive else { return }
        do {
            let r = try await SoapClient.shared.call(
                service: "ZXYJService", action: "GetZXYJWDCount",
                args: ApiArgs.auth([("UserID", s.userID)]), baseURL: s.baseURL, path: "pt/"
            )
            guard request == generation, !Task.isCancelled else { return }
            let fresh = try MailProtocol.count(r)
            if fresh != count {
                count = fresh
                revision += 1
            }
            refreshFailed = false
        } catch {
            if request == generation && !Task.isCancelled { refreshFailed = true }
        }
    }

    func didChangeMail() {
        revision += 1
        Task { await refresh() }
    }

    // 快速返回列表时也要等服务器完成已读写入。
    func markRead(_ id: String) {
        let s = SessionStore.current
        guard !id.isEmpty, s.isAlive, pending.insert(id).inserted else { return }
        readErrors[id] = nil
        Task {
            defer { pending.remove(id) }
            do {
                let r = try await SoapClient.shared.call(
                    service: "ZXYJService", action: "SetYjxxSdate",
                    args: ApiArgs.auth(MailProtocol.readArgs(id: id, session: s)),
                    baseURL: s.baseURL, path: "pt/"
                )
                guard r.ok else { throw SoapError.transport(r.message) }
                revision += 1
                await refresh()
            } catch {
                readErrors[id] = "标记已读失败，点击重试"
            }
        }
    }
}
