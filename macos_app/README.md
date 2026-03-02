# AutoScreenshot

一个简单的 macOS 状态栏应用，每 2 秒自动截取屏幕截图。

## 功能

- ⏱️ 每 2 秒自动截屏
- 📁 自定义截图保存位置（设置持久化）
- 📊 实时显示截图数量
- 📸 Feed 流查看历史截图
- ⌨️ 全局快捷键 `Cmd+Shift+S` 开始/停止
- 🎯 菜单栏状态显示
- 🖥️ 多显示器支持（跟随鼠标）

## 系统要求

- macOS 13.0 或更高版本
- Xcode 15 或更高版本（用于构建）

## 安装方法

### 方法 1：直接运行（推荐开发测试）

```bash
cd AutoScreenshot
swift run
```

### 方法 2：构建应用

```bash
cd AutoScreenshot
chmod +x build.sh
./build.sh

# 安装到应用程序文件夹
cp -r .build/release/AutoScreenshot.app /Applications/
```

## 使用方法

1. 启动应用后，主窗口会直接显示
2. 左侧是控制面板，右侧是截图历史 Feed 流
3. 选择截图保存文件夹（默认保存到桌面的 Screenshots 文件夹）
4. 点击「开始截屏」按钮，或使用 `Cmd+Shift+S` 快捷键
5. 截图将自动保存为 PNG 格式，并显示在右侧 Feed 流中

## 权限设置

首次运行需要授予**屏幕录制**权限：

1. 打开「系统设置」→「隐私与安全」→「屏幕录制」
2. 找到并启用「AutoScreenshot」
3. 重启应用

## 项目结构

```
AutoScreenshot/
├── Package.swift              # Swift Package Manager 配置
├── build.sh                   # 构建脚本
├── README.md                  # 本文件
└── Sources/
    └── AutoScreenshot/
        ├── AutoScreenshotApp.swift      # 应用入口
        ├── ContentView.swift            # SwiftUI 界面
        └── ScreenshotViewModel.swift    # 业务逻辑
```

## 技术栈

- **SwiftUI**: 用户界面
- **Combine**: 响应式编程
- **CoreGraphics**: 屏幕捕获
- **Swift Package Manager**: 依赖管理

## 注意事项

- 应用为 LSUIElement 类型，不会在 Dock 显示
- 截图间隔固定为 2 秒，如需修改请编辑 `ScreenshotViewModel.swift` 中的 `interval` 值
- 截图会占用磁盘空间，请定期清理
