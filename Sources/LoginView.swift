import SwiftUI

struct LoginView: View {
    @AppStorage("hasLoggedIn") private var hasLoggedIn = false
    @AppStorage("serverIndex") private var serverIndex = 0
    @AppStorage("username") private var username = ""
    @AppStorage("loginAction") private var loginAction = "Login"
    @AppStorage("customBaseURL") private var customBaseURL = ""

    @State private var password = ""
    @State private var probeMessage = ""
    @State private var isBusy = false
    @State private var showAlert = false
    @State private var alertText = ""

    private var baseURL: String {
        let custom = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty { return custom }
        return AppConfig.servers[min(serverIndex, AppConfig.servers.count - 1)].baseURL
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("单位") {
                    Text(AppConfig.tenant)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    TextField("登录账号", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("登录密码", text: $password)
                }

                Section("服务器") {
                    Picker("线路", selection: $serverIndex) {
                        ForEach(0..<AppConfig.servers.count, id: \.self) { i in
                            Text(AppConfig.servers[i].name).tag(i)
                        }
                    }
                    TextField("自定义地址（留空用上面的线路）", text: $customBaseURL)
                        .font(.footnote.monospaced())
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    Text(baseURL)
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)
                }

                Section("接口") {
                    TextField("登录方法名", text: $loginAction)
                        .font(.footnote.monospaced())
                    if !probeMessage.isEmpty {
                        Text(probeMessage)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button {
                        Task { await probe() }
                    } label: {
                        Label("检测服务器连通性", systemImage: "antenna.radiowaves.left.and.right")
                    }
                    .disabled(isBusy)

                    Button {
                        Task { await login() }
                    } label: {
                        Label("登录", systemImage: "arrow.right.to.line")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(isBusy || username.isEmpty || password.isEmpty)
                }

                if isBusy {
                    Section { ProgressView() }
                }
            }
            .navigationTitle(AppConfig.appName)
            .alert("提示", isPresented: $showAlert) {
                Button("好", role: .cancel) { }
            } message: {
                Text(alertText)
            }
        }
    }

    private func probe() async {
        isBusy = true
        defer { isBusy = false }
        do {
            let r = try await SoapClient.shared.call(
                service: "MainService",
                baseURL: baseURL
            )
            probeMessage = "连通 · HTTP \(r.statusCode) · \(r.summary)"
        } catch {
            probeMessage = "不可达 · \(error.localizedDescription)"
        }
    }

    private func login() async {
        isBusy = true
        defer { isBusy = false }
        do {
            let r = try await SoapClient.shared.call(
                service: "MainService",
                action: loginAction,
                params: ["userName": username, "passWord": password],
                baseURL: baseURL
            )
            if let j = r.json, (j["ResultState"] as? Bool) == true {
                hasLoggedIn = true
            } else {
                alertText = "登录返回：\(r.summary)\n\n原版登录报文需按接口清单校准字段名。"
                showAlert = true
            }
        } catch {
            alertText = error.localizedDescription
            showAlert = true
        }
    }
}


