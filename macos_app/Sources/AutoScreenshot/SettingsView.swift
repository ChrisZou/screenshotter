import SwiftUI
import Combine
import CoreGraphics
import UniformTypeIdentifiers
import Foundation
import ServiceManagement

extension Optional where Wrapped == String {
    var isNilOrEmpty: Bool {
        self?.isEmpty ?? true
    }
}

struct SettingsView: View {
    @ObservedObject var viewModel: ScreenshotViewModel
    @Environment(\.dismiss) private var dismiss

    // API Key
    @State private var kimiApiKey: String = ""
    @State private var seedApiKey: String = ""
    @State private var showAPIKey: Bool = false

    // Server
    @State private var serverURL: String = ""
    @State private var serverToken: String = ""
    @State private var showServerToken: Bool = false

    // 开机自启动
    @State private var launchAtLogin: Bool = false

    // 截图间隔选项（秒）
    let intervalOptions: [TimeInterval] = [1, 2, 3, 5, 10, 30, 60]

    var body: some View {
        VStack(spacing: 0) {
            // 标题栏
            HStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(LinearGradient(
                        colors: [AppTheme.mistBlue, AppTheme.skyBlue],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 28, height: 28)
                    .overlay(
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                    )
                    .shadow(color: AppTheme.mistBlue.opacity(0.25), radius: 4, y: 2)
                Text("设置")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(AppTheme.paleTeal)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 18)

            Divider()
                .overlay(AppTheme.border)

            // 设置内容
            ScrollView {
                VStack(spacing: 14) {
                    // 1. 保存路径设置
                    SettingSection(title: "保存路径", icon: "folder.fill", iconColor: AppTheme.mistBlue) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(viewModel.shortSavePath)
                                .font(.system(.body, design: .monospaced))
                                .foregroundStyle(AppTheme.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(AppTheme.contentBg)
                                .cornerRadius(7)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7)
                                        .stroke(AppTheme.border, lineWidth: 1)
                                )
                                .lineLimit(2)

                            HStack(spacing: 8) {
                                Button(action: { viewModel.chooseSaveFolder() }) {
                                    Label("更改路径", systemImage: "folder.badge.plus")
                                        .font(.system(size: 12, weight: .medium))
                                }
                                .buttonStyle(.bordered)
                                .tint(AppTheme.textSecondary)

                                Button(action: { viewModel.openSaveFolder() }) {
                                    Label("打开文件夹", systemImage: "arrow.up.forward.app")
                                        .font(.system(size: 12, weight: .medium))
                                }
                                .buttonStyle(.bordered)
                                .tint(AppTheme.textSecondary)
                            }
                        }
                    }

                    // 2. AI 模型选择
                    SettingSection(title: "AI 模型", icon: "brain.head.profile", iconColor: AppTheme.skyBlue) {
                        VStack(alignment: .leading, spacing: 10) {
                            CustomSegmentPicker(
                                selection: $viewModel.aiProvider,
                                options: ScreenshotViewModel.AIProvider.allCases,
                                label: { $0.displayName }
                            )

                            // 根据选择显示对应的 API Key 输入
                            if viewModel.aiProvider == .kimi {
                                apiKeyField(
                                    key: $kimiApiKey,
                                    placeholder: "输入 Kimi API Key",
                                    linkText: "获取 Kimi API Key →",
                                    linkURL: "https://platform.moonshot.cn/console/api-keys",
                                    isConfigured: !UserDefaults.standard.string(forKey: "kimiApiKey").isNilOrEmpty
                                )
                            } else {
                                apiKeyField(
                                    key: $seedApiKey,
                                    placeholder: "输入火山方舟 API Key",
                                    linkText: "获取火山方舟 API Key →",
                                    linkURL: "https://console.volcengine.com/ark/region:ark+cn-beijing/apiKey",
                                    isConfigured: !UserDefaults.standard.string(forKey: "arkApiKey").isNilOrEmpty
                                )
                            }
                        }
                    }

                    // 3. 服务器地址设置
                    SettingSection(title: "服务器地址", icon: "server.rack", iconColor: AppTheme.skyBlue) {
                        VStack(alignment: .leading, spacing: 8) {
                            TextField("https://your-server.com", text: $serverURL)
                                .textFieldStyle(.plain)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(AppTheme.contentBg)
                                .cornerRadius(7)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7)
                                        .stroke(AppTheme.border, lineWidth: 1)
                                )

                            if !serverURL.isEmpty {
                                Label("已配置", systemImage: "checkmark.circle.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(AppTheme.runningGreen)
                            } else {
                                Text("未配置时不会同步数据到服务器")
                                    .font(.system(size: 11))
                                    .foregroundStyle(AppTheme.textMuted)
                            }
                        }
                    }

                    // 4. Server Token 设置
                    SettingSection(title: "服务器认证 Token", icon: "lock.fill", iconColor: AppTheme.stopRed) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Group {
                                    if showServerToken {
                                        TextField("输入 Token", text: $serverToken)
                                    } else {
                                        SecureField("输入 Token", text: $serverToken)
                                    }
                                }
                                .textFieldStyle(.plain)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(AppTheme.contentBg)
                                .cornerRadius(7)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7)
                                        .stroke(AppTheme.border, lineWidth: 1)
                                )

                                Button(action: { showServerToken.toggle() }) {
                                    Image(systemName: showServerToken ? "eye.slash" : "eye")
                                        .foregroundStyle(AppTheme.paleTeal)
                                }
                                .buttonStyle(.borderless)
                            }

                            if !serverToken.isEmpty || !(UserDefaults.standard.string(forKey: "serverAuthToken") ?? "").isEmpty {
                                Label("已配置", systemImage: "checkmark.circle.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(AppTheme.runningGreen)
                            }
                        }
                    }

                    // 5. 截图间隔设置
                    SettingSection(title: "自动截屏间隔", icon: "timer", iconColor: AppTheme.paleTeal) {
                        VStack(alignment: .leading, spacing: 8) {
                            CustomSegmentPicker(
                                selection: $viewModel.screenshotInterval,
                                options: intervalOptions,
                                label: { formatInterval($0) }
                            )
                            .onChange(of: viewModel.screenshotInterval) { newValue in
                                viewModel.setScreenshotInterval(newValue)
                            }

                            Text("当前间隔: \(formatInterval(viewModel.screenshotInterval))")
                                .font(.system(size: 11))
                                .foregroundStyle(AppTheme.textMuted)
                        }
                    }

                    // 6. 截图质量设置
                    SettingSection(title: "截图质量", icon: "photo", iconColor: AppTheme.mistBlue) {
                        VStack(alignment: .leading, spacing: 8) {
                            CustomSegmentPicker(
                                selection: $viewModel.screenshotQuality,
                                options: ScreenshotViewModel.ScreenshotQuality.allCases,
                                label: { $0.displayName }
                            )
                            .onChange(of: viewModel.screenshotQuality) { newValue in
                                viewModel.setScreenshotQuality(newValue)
                            }

                            Text("降低质量可以减小文件大小，节省存储空间")
                                .font(.system(size: 11))
                                .foregroundStyle(AppTheme.textMuted)
                        }
                    }

                    // 7. 开机自启动
                    SettingSection(title: "开机自启动", icon: "power", iconColor: AppTheme.runningGreen) {
                        VStack(alignment: .leading, spacing: 8) {
                            Toggle("登录时自动启动", isOn: $launchAtLogin)
                                .toggleStyle(.switch)
                                .tint(AppTheme.runningGreen)
                                .onChange(of: launchAtLogin) { newValue in
                                    do {
                                        if newValue {
                                            try SMAppService.mainApp.register()
                                        } else {
                                            try SMAppService.mainApp.unregister()
                                        }
                                    } catch {
                                        print("Failed to \(newValue ? "enable" : "disable") launch at login: \(error)")
                                        launchAtLogin = !newValue
                                    }
                                }

                            Text("开启后，Mac 登录时将自动启动本应用")
                                .font(.system(size: 11))
                                .foregroundStyle(AppTheme.textMuted)
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 18)
            }

            Divider()
                .overlay(AppTheme.border)

            // 底部按钮
            HStack {
                Spacer()

                Button(action: { dismiss() }) {
                    Label("取消", systemImage: "xmark")
                        .font(.system(size: 13, weight: .medium))
                }
                .buttonStyle(.bordered)

                Button(action: saveSettings) {
                    Label("保存", systemImage: "checkmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.mistBlue)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
        }
        .frame(width: 520, height: 680)
        .background(AppTheme.sidebarBg)
        .onAppear {
            kimiApiKey = ""
            seedApiKey = ""
            serverURL = UserDefaults.standard.string(forKey: "serverBaseURL") ?? ""
            serverToken = UserDefaults.standard.string(forKey: "serverAuthToken") ?? ""
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    private func formatInterval(_ interval: TimeInterval) -> String {
        if interval < 60 {
            return "\(Int(interval))秒"
        } else {
            return "\(Int(interval / 60))分钟"
        }
    }

    @ViewBuilder
    private func apiKeyField(
        key: Binding<String>,
        placeholder: String,
        linkText: String,
        linkURL: String,
        isConfigured: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Group {
                    if showAPIKey {
                        TextField(placeholder, text: key)
                    } else {
                        SecureField(placeholder, text: key)
                    }
                }
                .textFieldStyle(.plain)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(AppTheme.contentBg)
                .cornerRadius(7)
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(AppTheme.border, lineWidth: 1)
                )

                Button(action: { showAPIKey.toggle() }) {
                    Image(systemName: showAPIKey ? "eye.slash" : "eye")
                        .foregroundStyle(AppTheme.paleTeal)
                }
                .buttonStyle(.borderless)

                Button(action: {
                    let pasteboard = NSPasteboard.general
                    if let string = pasteboard.string(forType: .string) {
                        key.wrappedValue = string.trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                }) {
                    Image(systemName: "doc.on.clipboard")
                        .foregroundStyle(AppTheme.paleTeal)
                }
                .buttonStyle(.borderless)
            }

            HStack {
                Link(linkText, destination: URL(string: linkURL)!)
                    .font(.system(size: 11))
                    .foregroundStyle(AppTheme.mistBlue)

                Spacer()

                if isConfigured && key.wrappedValue.isEmpty {
                    Label("已配置", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(AppTheme.runningGreen)
                }
            }
        }
    }

    private func saveSettings() {
        // 保存 AI 提供商
        viewModel.setAIProvider(viewModel.aiProvider)
        // 保存 Kimi API Key（如果用户输入了新的）
        if !kimiApiKey.isEmpty {
            viewModel.setKimiAPIKey(kimiApiKey)
        }
        // 保存 Seed API Key（如果用户输入了新的）
        if !seedApiKey.isEmpty {
            viewModel.setSeedAPIKey(seedApiKey)
        }
        // 保存服务器地址
        ServerSyncManager.shared.setBaseURL(serverURL)
        // 保存 Server Token
        if !serverToken.isEmpty {
            ServerSyncManager.shared.setAuthToken(serverToken)
        }
        dismiss()
    }
}

// 设置区块组件
struct SettingSection<Content: View>: View {
    let title: String
    let icon: String
    let iconColor: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 标题
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(iconColor)
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)
            }

            // 内容
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppTheme.cardBg)
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }
}

// 自定义 Segment Picker：整体圆角，中间 segment 无圆角
struct CustomSegmentPicker<T: Hashable>: View {
    @Binding var selection: T
    let options: [T]
    let label: (T) -> String

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                let isSelected = selection == option

                Button(action: { selection = option }) {
                    Text(label(option))
                        .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? .white : AppTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            isSelected
                                ? AnyShapeStyle(LinearGradient(
                                    colors: [AppTheme.skyBlue, AppTheme.mistBlue],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                  ))
                                : AnyShapeStyle(Color.clear)
                        )
                }
                .buttonStyle(.plain)

                // 分割线（最后一个不加）
                if index < options.count - 1 {
                    Rectangle()
                        .fill(AppTheme.border)
                        .frame(width: 1)
                }
            }
        }
        .background(AppTheme.contentBg)
        .cornerRadius(7)
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 7))
    }
}

#Preview {
    SettingsView(viewModel: ScreenshotViewModel())
}
