import SwiftUI

// MARK: - 空态页（服务端确无数据时使用）
struct DocEmptyView: View {
    let title: String
    let hint: String
    var body: some View {
        EmptyHint(text: hint)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 组织架构
struct OrgNode: Identifiable {
    let id: String
    let name: String
    let short: String
    let level: Int
}

struct OrgTreeView: View {
    @State private var nodes: [OrgNode] = []
    @State private var loading = true
    @State private var error: String?

    var body: some View {
        Group {
            if loading {
                ProgressView("加载中…").frame(maxWidth: .infinity, maxHeight: .infinity).background(OATheme.pageBG)
            } else if let error {
                EmptyHint(text: error)
            } else if nodes.isEmpty {
                EmptyHint(text: "没有相关数据")
            } else {
                List(nodes) { n in
                    HStack(spacing: 8) {
                        Image(systemName: n.level <= 1 ? "building.2" : "person.3")
                            .foregroundStyle(OATheme.blue)
                        Text(n.short.isEmpty ? n.name : n.short)
                            .font(.system(size: 15))
                        Spacer()
                    }
                    .padding(.leading, CGFloat(max(0, n.level - 1)) * 14)
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("组织架构")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async {
        let s = SessionStore.current
        do {
            let r = try await SoapClient.shared.call(
                service: "MainService",
                action: "GetDWXX",
                args: ApiArgs.auth([("SSDW", s.ssdw)]),
                baseURL: s.baseURL,
                path: "pt/"
            )
            if let arr = r.data as? [[String: Any]] {
                nodes = arr.map { d in
                    let name = (d["JGMC"] as? String) ?? ""
                    let short = (d["JGJC"] as? String) ?? ""
                    let lv = Int((d["Level"] as? String) ?? "") ?? Int((d["Level"] as? Int) ?? 0)
                    return OrgNode(id: (d["id"] as? String) ?? UUID().uuidString,
                                   name: name, short: short, level: lv)
                }
            }
        } catch { self.error = error.localizedDescription }
        loading = false
    }
}

// MARK: - 外出管理
struct OutingMenuView: View {
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    sectionTitle("车辆外出")
                    row("出车申请", icon: "home_wcsp_two") { OutingCarFormView() }
                    row("本人申请", icon: "home_wcsp_two") { CarApplyListView(title: "出车申请(本人)") }
                    row("本人批阅", icon: "home_wcsp_two") { CarApplyListView(title: "出车批阅(本人)") }

                    sectionTitle("人员外出")
                    row("外出申请", icon: "home_wcsp_two") { DocEmptyView(title: "外出申请", hint: "该模块的保存接口未在服务端开放") }
                    row("本人申请", icon: "home_wcsp_two") { DocEmptyView(title: "本人申请", hint: "没有本人外出申请记录") }
                    row("本人批阅", icon: "home_wcsp_two") { DocEmptyView(title: "本人批阅", hint: "没有待本人批阅的外出申请") }
                    Spacer(minLength: 30)
                }
            }
            .background(OATheme.pageBG)
        }
        .navigationTitle("外出申请")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sectionTitle(_ t: String) -> some View {
        HStack {
            Text(t).font(.system(size: 15)).foregroundStyle(OATheme.subText)
            Spacer()
        }
        .padding(.horizontal, 14)
        .frame(height: 38)
        .background(OATheme.pageBG)
    }

    private func row<V: View>(_ title: String, icon: String, @ViewBuilder dest: () -> V) -> some View {
        VStack(spacing: 0) {
            NavigationLink {
                dest()
            } label: {
                HStack {
                    Text(title)
                        .font(.system(size: 17))
                        .foregroundStyle(OATheme.text)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color(white: 0.72))
                }
                .padding(.horizontal, 14)
                .frame(height: 54)
                .background(Color.white)
            }
            .buttonStyle(.plain)
            Divider()
        }
    }
}

struct CarApplyListView: View {
    let title: String
    @State private var items: [[String: String]] = []
    @State private var loading = true
    @State private var error: String?

    var body: some View {
        Group {
            if loading {
                ProgressView("加载中…").frame(maxWidth: .infinity, maxHeight: .infinity).background(OATheme.pageBG)
            } else if let error {
                EmptyHint(text: error)
            } else if items.isEmpty {
                EmptyHint(text: "没有相关数据")
            } else {
                List(items.indices, id: \.self) { i in
                    let d = items[i]
                    VStack(alignment: .leading, spacing: 4) {
                        Text(d["GoAddress"] ?? d["Title"] ?? "出车申请").font(.system(size: 16))
                        HStack(spacing: 8) {
                            Text(d["CarSign"] ?? "")
                            Text(d["ReqTime"] ?? "")
                        }
                        .font(.system(size: 13)).foregroundStyle(OATheme.subText)
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async {
        let s = SessionStore.current
        do {
            let r = try await SoapClient.shared.call(
                service: "CrglService",
                action: "HQ_CRGL_CCLB",
                args: ApiArgs.auth([
                    ("UserID", s.userID), ("NRLX", "Q"),
                    ("RQ_Begin", OADate.compactYearsAgo(10)), ("RQ_End", OADate.compact(Date())),
                    ("CLID", "#"), ("YCR", ""), ("WCDD", ""),
                    ("pageindex", "1"), ("pagesize", "20")
                ]),
                baseURL: s.baseURL, path: "pt/"
            )
            if let arr = r.data as? [[String: Any]] {
                items = arr.map { d in
                    var m: [String: String] = [:]
                    for (k, v) in d { if let sv = v as? String { m[k] = sv } }
                    return m
                }
            }
        } catch { self.error = error.localizedDescription }
        loading = false
    }
}

/// 出车申请表单：车辆、驾驶员均取服务端真实列表
struct OutingCarFormView: View {
    @State private var cars: [(String, String)] = []
    @State private var drivers: [(String, String)] = []
    @State private var carIndex = 0
    @State private var driverIndex = 0
    @State private var whereText = ""
    @State private var reason = ""
    @State private var hint: String?

    private var s: UserSession { SessionStore.current }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ro("用 车 人：", s.userName)
                ro("用车部门：", s.orgName)
                picker("出车车辆：", cars, $carIndex)
                picker("驾 驶 员：", drivers, $driverIndex)
                ro("出车时间：", Self.now())
                ro("返回时间：", Self.tomorrow())
                field("出车地点：", "出车地点(必填)", $whereText)
                field("外出原因：", "", $reason)
                if let hint {
                    Text(hint).font(.footnote).foregroundStyle(.orange).padding(14)
                }
            }
        }
        .background(OATheme.pageBG)
        .navigationTitle("出车申请")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("保存") {
                    hint = "原版「出车申请」的保存接口未在服务端抓取到，暂不能提交。"
                }
            }
        }
        .task { await load() }
    }

    private func ro(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).font(.system(size: 16)).frame(width: 110, alignment: .leading)
            Text(v.isEmpty ? "—" : v).font(.system(size: 16)).foregroundStyle(OATheme.subText)
            Spacer()
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background(Color.white)
        .overlay(Divider(), alignment: .bottom)
    }

    private func picker(_ k: String, _ list: [(String, String)], _ idx: Binding<Int>) -> some View {
        HStack {
            Text(k).font(.system(size: 16)).frame(width: 110, alignment: .leading)
            if list.isEmpty {
                Text("加载中…").font(.system(size: 15)).foregroundStyle(OATheme.subText)
            } else {
                Picker("", selection: idx) {
                    ForEach(list.indices, id: \.self) { i in
                        Text(list[i].1).tag(i)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background(Color.white)
        .overlay(Divider(), alignment: .bottom)
    }

    private func field(_ k: String, _ ph: String, _ text: Binding<String>) -> some View {
        HStack {
            Text(k).font(.system(size: 16)).frame(width: 110, alignment: .leading)
            TextField(ph, text: text).font(.system(size: 16))
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background(Color.white)
        .overlay(Divider(), alignment: .bottom)
    }

    private static func now() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-M-d HH:mm"
        return f.string(from: Date())
    }

    private static func tomorrow() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-M-d HH:mm"
        return f.string(from: Date().addingTimeInterval(86400))
    }

    private func load() async {
        do {
            let c = try await SoapClient.shared.call(
                service: "CrglService", action: "HQ_CRGL_CLLB",
                args: ApiArgs.auth([
                    ("JGJB", "5"), ("JGJD", "01000000|35000000|35005000|\(s.ssdw)"),
                    ("SSDW", s.ssdw), ("ISCX", "0")
                ]),
                baseURL: s.baseURL, path: "pt/"
            )
            if let arr = c.data as? [[String: Any]] {
                cars = arr.compactMap { d -> (String, String)? in
                    let name = (d["CarName"] as? String) ?? ""
                    let sign = (d["CarSign"] as? String) ?? ""
                    if name.isEmpty { return nil }
                    return (name, name + "  " + sign)
                }
            }
            let d = try await SoapClient.shared.call(
                service: "CrglService", action: "HQ_Driver",
                args: ApiArgs.auth([
                    ("SSDW", s.ssdw), ("DWJB", "5"),
                    ("JGJD", "01000000|35000000|35005000|\(s.ssdw)")
                ]),
                baseURL: s.baseURL, path: "pt/"
            )
            if let arr = d.data as? [[String: Any]] {
                drivers = arr.compactMap { item -> (String, String)? in
                    let name = (item["XM"] as? String) ?? ""
                    let no = (item["YHBH"] as? String) ?? ""
                    if name.isEmpty { return nil }
                    return (no, name)
                }
            }
        } catch {
            hint = error.localizedDescription
        }
    }
}
