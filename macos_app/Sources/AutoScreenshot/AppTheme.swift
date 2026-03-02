import SwiftUI

/// 柔蓝奶油主题色
enum AppTheme {
    // MARK: - 调色板原色
    /// 雾蓝 #9FB3DF
    static let mistBlue = Color(red: 0.624, green: 0.702, blue: 0.875)
    /// 天蓝 #9EC6F3
    static let skyBlue = Color(red: 0.620, green: 0.776, blue: 0.953)
    /// 浅青 #BDDDE4
    static let paleTeal = Color(red: 0.741, green: 0.867, blue: 0.894)
    /// 奶油黄 #FFF1D5
    static let cream = Color(red: 1.0, green: 0.945, blue: 0.835)

    // MARK: - 背景色
    /// 侧边栏背景 #f5f6fa
    static let sidebarBg = Color(red: 0.961, green: 0.965, blue: 0.980)
    /// 主内容区背景 #faf8f2
    static let contentBg = Color(red: 0.980, green: 0.973, blue: 0.949)
    /// 卡片背景 #ffffff
    static let cardBg = Color.white
    /// 弱背景（锁屏/pending）#f3f4f6
    static let mutedBg = Color(red: 0.953, green: 0.957, blue: 0.965)

    // MARK: - 文字色
    /// 主文字 #3a3d4a
    static let textPrimary = Color(red: 0.227, green: 0.239, blue: 0.290)
    /// 次要文字 #8a8d9a
    static let textSecondary = Color(red: 0.541, green: 0.553, blue: 0.604)
    /// 弱文字 #b0b3bc
    static let textMuted = Color(red: 0.690, green: 0.702, blue: 0.737)
    /// 极弱文字 #c8c9ce
    static let textFaint = Color(red: 0.784, green: 0.788, blue: 0.808)

    // MARK: - 功能色
    /// 成功状态文字 #4a7fb5
    static let successText = Color(red: 0.290, green: 0.498, blue: 0.710)
    /// 成功状态背景
    static let successBg = Color(red: 0.620, green: 0.776, blue: 0.953).opacity(0.12)
    /// 失败状态文字 #c44452
    static let failText = Color(red: 0.769, green: 0.267, blue: 0.322)
    /// 失败状态背景 #fce8e6
    static let failBg = Color(red: 0.988, green: 0.910, blue: 0.902)
    /// 运行中绿 #4ade80
    static let runningGreen = Color(red: 0.290, green: 0.871, blue: 0.502)
    /// 停止红 #e74c5a
    static let stopRed = Color(red: 0.906, green: 0.298, blue: 0.353)
    /// 按钮文字 #6da1d4
    static let buttonText = Color(red: 0.427, green: 0.631, blue: 0.831)
    /// 按钮边框 #d3e7f5
    static let buttonBorder = Color(red: 0.827, green: 0.906, blue: 0.961)

    // MARK: - 分割线 & 边框
    /// 分割线/边框 #e8e6e0
    static let border = Color(red: 0.910, green: 0.902, blue: 0.878)

    // MARK: - 缩略图
    /// 缩略图背景浅 #e4eff2
    static let thumbBgLight = Color(red: 0.894, green: 0.937, blue: 0.949)
    /// 缩略图背景深 #d5e8ed
    static let thumbBgDark = Color(red: 0.835, green: 0.910, blue: 0.929)
}
