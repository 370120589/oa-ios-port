import SwiftUI

enum OATheme {
    /// 原版标题蓝（#1B7FD4 附近）
    static let blue = Color(red: 0.10, green: 0.50, blue: 0.84)
    static let barBlue = Color(red: 0.11, green: 0.55, blue: 0.90)
    static let pageBG = Color(red: 0.95, green: 0.95, blue: 0.96)
    static let text = Color(red: 0.10, green: 0.10, blue: 0.10)
    static let subText = Color(red: 0.45, green: 0.45, blue: 0.45)
}

/// 复刻原版白色标题栏：左侧三条杠，居中蓝色标题
struct OANavBar: View {
    let title: String

    var body: some View {
        HStack {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 20, weight: .regular))
                .foregroundStyle(OATheme.blue)
            Spacer()
            Text(title)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(OATheme.blue)
            Spacer()
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 20))
                .opacity(0)
        }
        .padding(.horizontal, 16)
        .frame(height: 46)
        .background(Color.white)
        .overlay(alignment: .bottom) { Divider() }
    }
}

/// 原版列表行：左侧彩色图标 + 标题 + 右侧箭头
struct OARow<Icon: View>: View {
    let icon: Icon
    let title: String
    var badge: String? = nil
    var showChevron = true
    var height: CGFloat = 54

    var body: some View {
        HStack(spacing: 12) {
            icon
            Text(title)
                .font(.system(size: 17))
                .foregroundStyle(OATheme.text)
            Spacer()
            if let badge {
                Text(badge)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color(red: 0.98, green: 0.20, blue: 0.16)))
            }
            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color(white: 0.72))
            }
        }
        .padding(.horizontal, 14)
        .frame(height: height)
        .background(Color.white)
    }
}

struct IconTile: View {
    let name: String
    var size: CGFloat = 26

    var body: some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
    }
}
