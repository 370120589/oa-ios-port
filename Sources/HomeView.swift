import SwiftUI

struct HomeView: View {
    @AppStorage("hasLoggedIn") private var hasLoggedIn = false
    @AppStorage("username") private var username = ""

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(AppConfig.modules) { m in
                        NavigationLink {
                            ModuleView(module: m)
                        } label: {
                            VStack(spacing: 10) {
                                Image(systemName: m.symbol)
                                    .font(.system(size: 26))
                                    .foregroundStyle(.tint)
                                    .frame(height: 32)
                                Text(m.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.primary)
                                Text(m.service)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .navigationTitle(AppConfig.appName)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("退出") { hasLoggedIn = false }
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Text(username.isEmpty ? "未登录" : username)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct ModuleView: View {
    let module: AppConfig.Module
    @State private var output = "尚未调用"
    @State private var busy = false
    @State private var actionName = "GetList"

    var body: some View {
        List {
            Section("对应原版") {
                Text(module.subtitle).font(.footnote.monospaced())
            }
            Section("接口") {
                Text("\(module.service).asmx").font(.footnote.monospaced())
                Text(output).font(.footnote).foregroundStyle(.secondary)
            }
            Section {
                Button("发起一次接口探测") { Task { await ping() } }
                    .disabled(busy)
            }

            Section("列表接口") {
                TextField("方法名", text: $actionName)
                    .font(.footnote.monospaced())
                NavigationLink {
                    BusinessListView(module: module, action: actionName)
                } label: {
                    Label("打开列表页", systemImage: "list.bullet")
                }
            }
            Section {
                Text("该模块的业务界面需按原版 Activity 逐项实现，接口字段见随包附带的《接口清单》。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(module.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func ping() async {
        busy = true
        defer { busy = false }
        let base = AppConfig.servers[min(UserDefaults.standard.integer(forKey: "serverIndex"), AppConfig.servers.count - 1)].baseURL
        do {
            let r = try await SoapClient.shared.call(service: module.service, baseURL: base)
            output = "HTTP \(r.statusCode) · \(r.summary)"
        } catch {
            output = error.localizedDescription
        }
    }
}

