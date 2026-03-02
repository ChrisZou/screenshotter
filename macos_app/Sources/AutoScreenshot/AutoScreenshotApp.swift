import SwiftUI
import Combine
import AppKit

@main
struct AutoScreenshotApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var viewModel: ScreenshotViewModel!
    var statusBarItem: NSStatusItem!
    private var cancellable: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 设置为普通应用（同时显示 Dock 图标和状态栏图标）
        NSApp.setActivationPolicy(.regular)

        // 设置应用图标
        if let iconURL = Bundle.module.url(forResource: "AppIcon", withExtension: "icns"),
           let icon = NSImage(contentsOf: iconURL) {
            NSApp.applicationIconImage = icon
        }

        // 创建 ViewModel
        viewModel = ScreenshotViewModel()

        // 设置状态栏图标
        setupStatusBar()

        // 监听录制状态变化，更新状态栏图标
        cancellable = viewModel.$isRunning.sink { [weak self] isRunning in
            self?.updateStatusBarIcon(isRunning: isRunning)
        }

        // 创建主窗口
        setupMainWindow()

        // 启动时显示主窗口
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func updateStatusBarIcon(isRunning: Bool) {
        guard let button = statusBarItem?.button else { return }
        let symbolName = isRunning ? "record.circle" : "camera.fill"
        if let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "自动截屏") {
            image.isTemplate = true
            button.image = image
        }
    }

    func setupStatusBar() {
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusBarItem.button {
            button.image = NSImage(systemSymbolName: "camera.fill", accessibilityDescription: "自动截屏")
            button.image?.isTemplate = true
            button.action = #selector(toggleWindow)
            button.target = self
        }

        // 创建菜单
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "显示/隐藏窗口", action: #selector(toggleWindow), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "开始截屏", action: #selector(startScreenshot), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "停止截屏", action: #selector(stopScreenshot), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "设置...", action: #selector(showSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "退出", action: #selector(quitApp), keyEquivalent: "q"))

        statusBarItem.menu = menu
    }

    func setupMainWindow() {
        let contentView = ContentView(viewModel: self.viewModel)

        window = NSWindow(
            contentRect: NSRect(x: 200, y: 200, width: 1100, height: 700),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "自动截屏工具"
        window.contentView = NSHostingView(rootView: contentView)
        window.isReleasedWhenClosed = false
    }

    @objc func toggleWindow() {
        if window.isVisible {
            window.orderOut(nil)
        } else {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    @objc func startScreenshot() {
        if !viewModel.isRunning {
            viewModel.start()
        }
    }

    @objc func stopScreenshot() {
        if viewModel.isRunning {
            viewModel.stop()
        }
    }

    @objc func showSettings() {
        // 显示窗口并打开设置
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        // 触发设置显示需要其他方式，这里先简单显示窗口
    }

    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false // 关闭窗口不退出应用
    }
}
