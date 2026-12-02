# OA 移动办公 · iOS 工程骨架

原包：`D:\迅雷下载\OA.apk`（`com.hzec.app.oa.fujian`，福建省消防救援总队移动办公）

## 这是什么

一套可在 Xcode 打开、编译、签名的原生 SwiftUI 工程。已打通**真实服务器配置**与 **SOAP 传输层**，登录页、首页模块矩阵、模块探测页可直接运行。业务界面（公文处理、在线用印、呈批件等 40+ 页面）仍需按《接口清单》逐项实现。

## 目录

```
OA-iOS-Port/
├── project.yml          XcodeGen 工程定义
├── Info.plist           ATS 明文例外、权限文案
└── Sources/
    ├── OAOfficeApp.swift    入口
    ├── ServerConfig.swift   三台服务器 + 6 个服务 + 模块清单
    ├── SoapClient.swift     SOAP 1.1 over HTTP，解析 JSON 门面
    ├── LoginView.swift      线路选择、连通性检测、登录
    └── HomeView.swift       模块矩阵 + 接口探测
```

## 生成工程并编译

方式一（推荐，需先装 XcodeGen）：

```bash
brew install xcodegen
cd OA-iOS-Port
xcodegen generate
open OAOffice.xcodeproj
```

方式二（不用 XcodeGen）：
Xcode → New Project → iOS App（SwiftUI，名称 `OAOffice`）→ 删掉模板生成的 `ContentView.swift` 与 `*App.swift` → 把 `Sources/` 下 5 个文件拖进工程 → 把 `Info.plist` 内容合并进 Target 的 Info 页签。

## 签名出 IPA

1. Xcode → Signing & Capabilities → Team 选你的开发者账号，Bundle Identifier 改成一个你独占的（如 `com.zhangjianh.oa`）
2. 真机连接或选 Generic iOS Device
3. Product → Archive → Distribute App
   - 自用签名：选 **Ad Hoc** 或 **Development**
   - 企业内分发：选 **Enterprise**
   - 拿到 `.ipa` 后用 Apple Configurator / AltStore / 签名服务安装
4. 命令行版：`xcodebuild -project OAOffice.xcodeproj -scheme OAOffice -configuration Release -archivePath build/OAOffice.xcarchive archive`

## 已经验证过的部分

- `POST http://218.66.59.180:185/MainService.asmx` 返回 200，响应体为 JSON：`{"ResultState":false,"ResultMessage":"连接失败",...}`
- `?WSDL` 的 GET 请求被服务端拒绝（405），所以接口字段无法从 WSDL 直接取，只能从 dex 里反解
- 三台服务器：`218.66.59.180:185`、`59.202.23.230:185`、`192.168.11.21:85`（内网）

## 待你或开发者补齐

- 登录报文的确切字段名（当前按 `userName` / `passWord` 试探，方法名默认 `Login`，界面可改）
- 各业务接口的 SOAP Action 与参数（原版用 ksoap2 动态拼装，需按界面抓包确认）
- 40+ 个业务页面
- 附件上传（原版走 tiff/webp 原生库，iOS 需用 ImageIO 替换）
- 账号密码当前存 UserDefaults，正式分发前请改 Keychain

## 法律与合规

该客户端属于单位内部系统，自用移植没问题；对外分发需单位书面授权，并遵守等保与数据安全要求。
