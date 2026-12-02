import SwiftUI

struct LoginView: View {
    @AppStorage("hasLoggedIn") private var hasLoggedIn = false
    @AppStorage("serverIndex") private var serverIndex = 0
    @AppStorage("username") private var username = ""
    @AppStorage("loginAction") private var loginAction = "Login"
    @AppStorage("customBaseURL") private var customBaseURL = ""
    @AppStorage("autoLogin") private var autoLogin = true

    @State private var password = ""
    @State private var isBusy = false
    @State private var showAlert = false
    @State private var alertText = ""
    @State private var showSettings = false

    private var baseURL: String {
        let custom = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty { return custom }
        return AppConfig.servers[min(serverIndex, AppConfig.servers.count - 1)].baseURL
    }

    var body: some View {
        ZStack {
            Image("LoginBg")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer(minLength: 40)

                VStack(spacing: 10) {
                    Image("LoginLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 92)
                        .padding(.bottom, 6)
                    Text(AppConfig.tenant)
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.85))
                    Text(AppConfig.appName)
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .padding(.bottom, 46)

                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        Image("LoginUser")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 22, height: 22)
                        TextField("请输入用户名", text: $username)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    .padding(.horizontal, 18)
                    .frame(height: 52)

                    Divider().padding(.leading, 48)

                    HStack(spacing: 10) {
                        Image("LoginLock")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 22, height: 22)
                        SecureField("请输入密码", text: $password)
                    }
                    .padding(.horizontal, 18)
                    .frame(height: 52)
                }
                .background(Color.white.opacity(0.96), in: RoundedRectangle(cornerRadius: 12))
                .foregroundStyle(.black)
                .padding(.horizontal, 28)

                HStack {
                    Button {
                        autoLogin.toggle()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: autoLogin ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(autoLogin ? Color.white : Color.white.opacity(0.6))
                            Text("下次自动登录")
                                .font(.footnote)
                                .foregroundStyle(.white.opacity(0.9))
                        }
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    Text("帮助手册")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                }
                .padding(.horizontal, 34)
                .padding(.top, 14)

                Button {
                    Task { await login() }
                } label: {
                    Group {
                        if isBusy {
                            ProgressView().tint(.white)
                        } else {
                            Text("登录").font(.headline)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                }
                .background(Color(red: 0.12, green: 0.55, blue: 0.95), in: RoundedRectangle(cornerRadius: 25))
                .foregroundStyle(.white)
                .padding(.horizontal, 28)
                .padding(.top, 26)
                .disabled(isBusy)

                Spacer()

                HStack {
                    Text("版本号：\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.6")")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.55))
                    Spacer()
                    Button {
                        showSettings = true
                    } label: {
                        Label("设置", systemImage: "gearshape")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.75))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 18)
            }
        }
        .alert("提示", isPresented: $showAlert) {
            Button("好", role: .cancel) { }
        } message: {
            Text(alertText)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(serverIndex: $serverIndex, customBaseURL: $customBaseURL, action: $loginAction, currentURL: baseURL)
        }
    }

    private func login() async {
        isBusy = true
        defer { isBusy = false }

        guard !username.isEmpty, !password.isEmpty else {
            alertText = "请输入用户名和密码"
            showAlert = true
            return
        }

        do {
            let imei = UIDevice.current.identifierForVendor?
                .uuidString.replacingOccurrences(of: "-", with: "") ?? ""
            let args: [(String, String)] = [
                ("Acc", username),
                ("Pwd", password),
                ("IMEI", String(imei.prefix(16))),
                ("Phone", ""),
                ("Gis", "维度：\n经度："),
                ("ACCOUNT", LocalServer.appAccount),
                ("PASSWORD", LocalServer.appPassword)
            ]
            let r = try await SoapClient.shared.call(
                service: "MainService",
                action: "Login_GIS",
                args: args,
                baseURL: baseURL
            )
            guard r.ok, let dict = r.data as? [String: Any] else {
                alertText = "登录失败：\(r.message)"
                showAlert = true
                return
            }
            var s = UserSession()
            s.userID = dict["UserID"] as? String ?? ""
            s.zhid = dict["ZHID"] as? String ?? ""
            s.ssdw = dict["SSDW"] as? String ?? ""
            s.userName = dict["UserName"] as? String ?? ""
            s.orgName = dict["JGMC"] as? String ?? ""
            s.unitCode = dict["BSDWBM"] as? String ?? ""
            s.baseURL = baseURL
            SessionStore.current = s
            hasLoggedIn = true
        } catch {
            alertText = error.localizedDescription
            showAlert = true
        }
    }
}

struct SettingsView: View {
    @Binding var serverIndex: Int
    @Binding var customBaseURL: String
    @Binding var action: String
    let currentURL: String

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("线路") {
                    Picker("线路", selection: $serverIndex) {
                        ForEach(0..<AppConfig.servers.count, id: \.self) { i in
                            Text(AppConfig.servers[i].name).tag(i)
                        }
                    }
                    TextField("自定义地址", text: $customBaseURL)
                        .font(.footnote.monospaced())
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                }
                Section("当前地址") {
                    Text(currentURL).font(.footnote.monospaced()).foregroundStyle(.secondary)
                }
                Section("登录接口") {
                    TextField("方法名", text: $action).font(.footnote.monospaced())
                }
                Section("网络诊断") {
                    Text("ATS 允许 HTTP：\(atsAllowsHTTP ? "是" : "否")")
                        .foregroundStyle(atsAllowsHTTP ? Color.green : Color.red)
                    Text("运行包：\(Bundle.main.bundleIdentifier ?? "?") / v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?")")
                        .font(.footnote.monospaced())
                    Button(diagText == nil ? "测试服务器连通" : "重新测试") {
                        Task { await probe() }
                    }
                    if let diagText {
                        Text(diagText).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("服务器设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    @State private var diagText: String?

    private var atsAllowsHTTP: Bool {
        guard let ats = Bundle.main.infoDictionary?["NSAppTransportSecurity"] as? [String: Any],
              let v = ats["NSAllowsArbitraryLoads"] else { return false }
        return (v as? Bool) ?? (v as? String == "YES")
    }

    private func probe() async {
        diagText = "测试中…"
        do {
            let r = try await SoapClient.shared.call(
                service: "MainService",
                action: "TestService",
                args: [
                    ("ACCOUNT", LocalServer.appAccount),
                    ("PASSWORD", LocalServer.appPassword)
                ],
                baseURL: currentURL
            )
            diagText = "HTTP \(r.statusCode)｜\(r.raw.prefix(160))"
        } catch {
            diagText = "错误：\(error.localizedDescription)"
        }
    }
}

