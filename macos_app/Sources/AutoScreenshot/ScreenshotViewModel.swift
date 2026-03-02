import SwiftUI
import Combine
import CoreGraphics
import UniformTypeIdentifiers
import Foundation

@MainActor
class ScreenshotViewModel: ObservableObject {
    @Published var isRunning = false
    @Published var screenshotCount = 0
    @Published var savePath: String = ""
    @Published var hasSavePath = false
    @Published var hasAPIKey: Bool = false
    @Published var aiProvider: AIProvider = .seed

    private var timer: Timer?
    @Published var screenshotInterval: TimeInterval = 2.0
    @Published var screenshotQuality: ScreenshotQuality = .original
    private let historyManager = ScreenshotHistoryManager.shared
    private let intervalKey = "screenshotInterval"
    private let qualityKey = "screenshotQuality"
    private let aiProviderKey = "aiProvider"

    // AI 提供商选项
    enum AIProvider: String, CaseIterable, Hashable {
        case kimi = "kimi"
        case seed = "seed"

        var displayName: String {
            switch self {
            case .kimi: return "Kimi"
            case .seed: return "Seed 2.0 Lite"
            }
        }
    }

    // 截图质量选项
    enum ScreenshotQuality: String, CaseIterable {
        case original = "original"      // 原始分辨率
        case high = "high"              // 高质量 (75%)
        case medium = "medium"          // 中等质量 (50%)
        case low = "low"                // 低质量 (25%)

        var displayName: String {
            switch self {
            case .original: return "原始分辨率"
            case .high: return "高质量 (75%)"
            case .medium: return "中等质量 (50%)"
            case .low: return "低质量 (25%)"
            }
        }

        var scale: CGFloat {
            switch self {
            case .original: return 1.0
            case .high: return 0.75
            case .medium: return 0.5
            case .low: return 0.25
            }
        }
    }
    private var kimiClient: KimiAPIClient
    private var seedClient: SeedAPIClient
    
    var shortSavePath: String {
        if savePath.isEmpty {
            return "未选择"
        }
        // 将完整路径转换为 ~/ 开头的简写形式
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if savePath.hasPrefix(home) {
            let relativePath = String(savePath.dropFirst(home.count))
            return "~\(relativePath)"
        }
        return savePath
    }
    
    // UserDefaults keys
    private let savePathKey = "savePath"
    
    init() {
        // 初始化 API 客户端
        kimiClient = KimiAPIClient()
        seedClient = SeedAPIClient()

        // 从 UserDefaults 读取 AI 提供商
        if let savedProvider = UserDefaults.standard.string(forKey: aiProviderKey),
           let provider = AIProvider(rawValue: savedProvider) {
            aiProvider = provider
        }

        // 根据当前提供商检查 API Key
        switch aiProvider {
        case .kimi: hasAPIKey = kimiClient.hasApiKey
        case .seed: hasAPIKey = seedClient.hasApiKey
        }

        // 从 UserDefaults 读取截图间隔
        if let savedInterval = UserDefaults.standard.value(forKey: intervalKey) as? Double {
            screenshotInterval = savedInterval
        }

        // 从 UserDefaults 读取截图质量
        if let savedQuality = UserDefaults.standard.string(forKey: qualityKey),
           let quality = ScreenshotQuality(rawValue: savedQuality) {
            screenshotQuality = quality
        }

        // 从 UserDefaults 读取保存的路径
        if let savedPath = UserDefaults.standard.string(forKey: savePathKey), !savedPath.isEmpty,
           FileManager.default.fileExists(atPath: savedPath) {
            savePath = savedPath
            hasSavePath = true
        } else {
            // 使用默认路径
            let desktop = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Desktop")
                .appendingPathComponent("Screenshots")
            savePath = desktop.path
            hasSavePath = true
            try? FileManager.default.createDirectory(at: desktop, withIntermediateDirectories: true)
            UserDefaults.standard.set(savePath, forKey: savePathKey)
        }
        
        // 监听重新分析通知
        NotificationCenter.default.addObserver(
            forName: .reanalyzeRecord,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let record = notification.object as? ScreenshotRecord {
                Task { @MainActor in
                    self?.reanalyze(record: record)
                }
            }
        }
        
        // 启动时自动重新分析失败的记录
        Task {
            await autoReanalyzeFailedRecords()
        }

        // 启动后自动开始截图
        Task {
            start()
        }
    }
    
    /// 启动时自动重新分析失败的记录
    private func autoReanalyzeFailedRecords() async {
        // 等待一小段时间确保界面加载完成
        try? await Task.sleep(nanoseconds: 1_000_000_000) // 1秒
        
        // 只有配置了 API Key 才自动重分析
        guard currentProviderHasKey else {
            return
        }

        let failedRecords = historyManager.recordsNeedingReanalysis

        guard !failedRecords.isEmpty else { return }
        
        for record in failedRecords {
            reanalyze(record: record)
            // 间隔一点时间，避免同时发起太多请求
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5秒
        }
    }
    
    func setKimiAPIKey(_ key: String) {
        UserDefaults.standard.set(key, forKey: "kimiApiKey")
        kimiClient = KimiAPIClient(apiKey: key)
        if aiProvider == .kimi { hasAPIKey = kimiClient.hasApiKey }
    }

    func setSeedAPIKey(_ key: String) {
        UserDefaults.standard.set(key, forKey: "arkApiKey")
        seedClient = SeedAPIClient(apiKey: key)
        if aiProvider == .seed { hasAPIKey = seedClient.hasApiKey }
    }

    func setAIProvider(_ provider: AIProvider) {
        aiProvider = provider
        UserDefaults.standard.set(provider.rawValue, forKey: aiProviderKey)
        switch provider {
        case .kimi: hasAPIKey = kimiClient.hasApiKey
        case .seed: hasAPIKey = seedClient.hasApiKey
        }
    }

    /// 使用当前选择的 AI 提供商分析截图
    private func analyzeWithCurrentProvider(imagePath: String) async throws -> String {
        switch aiProvider {
        case .kimi:
            return try await kimiClient.analyzeScreenshot(imagePath: imagePath)
        case .seed:
            return try await seedClient.analyzeScreenshot(imagePath: imagePath)
        }
    }

    /// 当前提供商是否配置了 API Key
    private var currentProviderHasKey: Bool {
        switch aiProvider {
        case .kimi: return kimiClient.hasApiKey
        case .seed: return seedClient.hasApiKey
        }
    }

    func setScreenshotInterval(_ interval: TimeInterval) {
        UserDefaults.standard.set(interval, forKey: intervalKey)
        screenshotInterval = interval
    }

    func setScreenshotQuality(_ quality: ScreenshotQuality) {
        UserDefaults.standard.set(quality.rawValue, forKey: qualityKey)
        screenshotQuality = quality
    }

    func reanalyze(record: ScreenshotRecord) {
        guard record.analysisStatus != .analyzing else { return }
        guard currentProviderHasKey else {
            historyManager.markFailed(for: record.id, error: "请先配置 API Key")
            return
        }

        // 标记为正在分析
        historyManager.markAnalyzing(for: record.id)

        // 异步重新分析
        Task {
            do {
                let description = try await analyzeWithCurrentProvider(imagePath: record.path)
                await MainActor.run {
                    historyManager.markSuccess(for: record.id, description: description)
                }
            } catch {
                await MainActor.run {
                    historyManager.markFailed(for: record.id, error: "API 错误: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func setupDefaultPath() {
        let desktop = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Desktop")
            .appendingPathComponent("Screenshots")
        savePath = desktop.path
        hasSavePath = true
        
        // 创建目录
        try? FileManager.default.createDirectory(at: desktop, withIntermediateDirectories: true)
        
        // 保存到 UserDefaults
        UserDefaults.standard.set(savePath, forKey: savePathKey)
    }
    
    func toggleRunning() {
        if isRunning {
            stop()
        } else {
            start()
        }
    }
    
    func start() {
        guard !isRunning else { return }
        
        // 检查权限
        if !hasScreenRecordingPermission() {
            showPermissionAlert()
            return
        }
        
        isRunning = true
        
        // 立即截一张
        takeScreenshot()
        
        // 启动定时器
        timer = Timer.scheduledTimer(withTimeInterval: screenshotInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.takeScreenshot()
            }
        }
    }
    
    func stop() {
        isRunning = false
        timer?.invalidate()
        timer = nil
    }
    
    /// 检测屏幕是否锁定
    private func isScreenLocked() -> Bool {
        let dict = CGSessionCopyCurrentDictionary() as? [String: Any]
        return dict?["CGSSessionScreenIsLocked"] as? Bool ?? false
    }

    private func takeScreenshot() {
        // 锁屏时记录一条锁屏状态，不截图
        if isScreenLocked() {
            let recordId = historyManager.addRecord(
                filename: "",
                path: "",
                displayID: 0,
                isLocked: true
            )
            historyManager.markSuccess(for: recordId, description: "锁屏")
            return
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        let timestamp = formatter.string(from: Date())
        
        let filename = "screenshot_\(timestamp).png"
        let fileURL = URL(fileURLWithPath: savePath).appendingPathComponent(filename)
        
        // 获取鼠标所在的显示器（即当前用户关注的显示器）
        guard let targetDisplay = getDisplayWithMouseCursor() else {
            return
        }

        // 捕获指定显示器
        guard let screenshot = CGDisplayCreateImage(targetDisplay) else {
            return
        }

        // 根据质量设置缩放图片
        let finalImage: CGImage
        if screenshotQuality != .original {
            let scale = screenshotQuality.scale
            let newWidth = Int(CGFloat(screenshot.width) * scale)
            let newHeight = Int(CGFloat(screenshot.height) * scale)

            if let resized = resizeImage(screenshot, to: CGSize(width: newWidth, height: newHeight)) {
                finalImage = resized
            } else {
                finalImage = screenshot
            }
        } else {
            finalImage = screenshot
        }

        // 保存为 PNG
        guard let destination = CGImageDestinationCreateWithURL(fileURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            return
        }

        CGImageDestinationAddImage(destination, finalImage, nil)

        if CGImageDestinationFinalize(destination) {
            screenshotCount += 1
            
            // 添加到历史记录
            let recordId = historyManager.addRecord(
                filename: filename,
                path: fileURL.path,
                displayID: targetDisplay
            )
            
            // 异步分析屏幕内容
            Task {
                historyManager.markAnalyzing(for: recordId)

                do {
                    let description = try await analyzeWithCurrentProvider(imagePath: fileURL.path)
                    await MainActor.run {
                        historyManager.markSuccess(for: recordId, description: description)
                    }
                } catch {
                    await MainActor.run {
                        historyManager.markFailed(for: recordId, error: "API 错误: \(error.localizedDescription)")
                    }
                }
            }
        }
    }
    
    /// 获取鼠标指针所在的显示器ID
    private func getDisplayWithMouseCursor() -> CGDirectDisplayID? {
        // 获取鼠标位置（使用 CGEvent 获取更准确的全局坐标）
        let mouseLocation = CGEvent(source: nil)?.location ?? .zero
        
        // 获取所有在线显示器并打印信息
        let maxOnlineDisplays: UInt32 = 16
        var onlineDisplays = [CGDirectDisplayID](repeating: 0, count: Int(maxOnlineDisplays))
        var onlineCount: UInt32 = 0
        
        CGGetOnlineDisplayList(maxOnlineDisplays, &onlineDisplays, &onlineCount)

        for i in 0..<Int(onlineCount) {
            let display = onlineDisplays[i]
            let bounds = CGDisplayBounds(display)

            if bounds.contains(mouseLocation) {
                return display
            }
        }

        // 尝试使用 CGGetDisplaysWithPoint
        let maxDisplays: UInt32 = 8
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(maxDisplays))
        var displayCount: UInt32 = 0

        let error = CGGetDisplaysWithPoint(mouseLocation, maxDisplays, &displays, &displayCount)
        if error == .success && displayCount > 0 {
            return displays[0]
        }

        return CGMainDisplayID()
    }
    
    /// 获取当前聚焦窗口所在的显示器ID（备选方案）
    private func getDisplayWithActiveWindow() -> CGDirectDisplayID? {
        // 获取当前前台应用
        guard let frontApp = NSWorkspace.shared.frontmostApplication else {
            return CGMainDisplayID()
        }
        
        // 使用 AppleScript 获取当前窗口位置
        let pid = frontApp.processIdentifier
        
        // 尝试获取窗口列表，找到属于前台应用的窗口
        let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
            as? [[String: Any]] ?? []
        
        for window in windowList {
            if let windowPID = window[kCGWindowOwnerPID as String] as? pid_t,
               windowPID == pid,
               let bounds = window[kCGWindowBounds as String] as? [String: CGFloat] {
                let x = bounds["X"] ?? 0
                let y = bounds["Y"] ?? 0
                let windowCenter = CGPoint(x: x + (bounds["Width"] ?? 100) / 2,
                                          y: y + (bounds["Height"] ?? 100) / 2)
                
                // 获取该窗口中心点所在的显示器
                return getDisplayContaining(point: windowCenter)
            }
        }
        
        return CGMainDisplayID()
    }
    
    /// 获取包含指定点的显示器
    private func getDisplayContaining(point: CGPoint) -> CGDirectDisplayID? {
        let maxDisplays: UInt32 = 16
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(maxDisplays))
        var displayCount: UInt32 = 0
        
        let error = CGGetOnlineDisplayList(maxDisplays, &displays, &displayCount)
        guard error == .success else {
            return CGMainDisplayID()
        }
        
        for i in 0..<Int(displayCount) {
            let display = displays[i]
            let bounds = CGDisplayBounds(display)
            if bounds.contains(point) {
                return display
            }
        }
        
        return CGMainDisplayID()
    }
    
    func chooseSaveFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "选择截图保存位置"
        
        if panel.runModal() == .OK {
            if let url = panel.url {
                savePath = url.path
                hasSavePath = true
                // 保存到 UserDefaults
                UserDefaults.standard.set(savePath, forKey: savePathKey)
            }
        }
    }
    
    func openSaveFolder() {
        let url = URL(fileURLWithPath: savePath)
        NSWorkspace.shared.open(url)
    }
    
    /// 缩放图片
    private func resizeImage(_ image: CGImage, to size: CGSize) -> CGImage? {
        let width = Int(size.width)
        let height = Int(size.height)
        let bitsPerComponent = image.bitsPerComponent
        let bytesPerRow = image.bytesPerRow

        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: bitsPerComponent,
            bytesPerRow: bytesPerRow,
            space: image.colorSpace ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: image.bitmapInfo.rawValue
        ) else {
            return nil
        }

        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        return context.makeImage()
    }

    private func hasScreenRecordingPermission() -> Bool {
        // 尝试捕获屏幕来检查权限
        let id = CGMainDisplayID()
        guard CGDisplayCreateImage(id) != nil else {
            return false
        }
        return true
    }
    
    private func showPermissionAlert() {
        let alert = NSAlert()
        alert.messageText = "需要屏幕录制权限"
        alert.informativeText = "请前往 系统设置 > 隐私与安全 > 屏幕录制，启用此应用。"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "打开设置")
        alert.addButton(withTitle: "取消")
        
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
        }
    }
    
}
