import SwiftUI

struct ContentView: View {
    @StateObject var viewModel = ScreenshotViewModel()

    var body: some View {
        HStack(spacing: 0) {
            // 左侧控制面板（固定宽度）
            ControlPanel(viewModel: viewModel)
                .frame(width: 280)

            Divider()
                .overlay(AppTheme.border)

            // 右侧 Feed 流
            HistoryFeedView()
        }
        .frame(minWidth: 900, minHeight: 600)
    }
}

// 左侧控制面板
struct ControlPanel: View {
    @ObservedObject var viewModel: ScreenshotViewModel
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 20) {
            // 标题
            HStack {
                // 雾蓝→天蓝渐变图标
                RoundedRectangle(cornerRadius: 9)
                    .fill(LinearGradient(
                        colors: [AppTheme.mistBlue, AppTheme.skyBlue],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 32, height: 32)
                    .shadow(color: AppTheme.mistBlue.opacity(0.35), radius: 5, x: 0, y: 3)
                    .overlay(
                        Image(systemName: "camera.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                    )
                Text("自动截屏")
                    .font(.title2)
                    .bold()
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                Button(action: { showSettings = true }) {
                    Image(systemName: "gearshape")
                        .font(.title3)
                        .foregroundStyle(AppTheme.paleTeal)
                }
                .buttonStyle(.borderless)
                .sheet(isPresented: $showSettings) {
                    SettingsView(viewModel: viewModel)
                }
            }
            .padding(.top, 20)
            .padding(.horizontal, 16)

            // 状态卡片
            VStack(spacing: 0) {
                StatusRow(
                    icon: "circle.fill",
                    iconColor: viewModel.isRunning ? AppTheme.runningGreen : AppTheme.stopRed,
                    iconSize: 8,
                    label: "状态",
                    value: viewModel.isRunning ? "运行中" : "已停止"
                )
                Divider().overlay(AppTheme.border.opacity(0.5))
                StatusRow(
                    icon: "photo.stack",
                    iconColor: AppTheme.mistBlue,
                    iconSize: 14,
                    label: "已截屏",
                    value: "\(viewModel.screenshotCount) 张"
                )
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 16)
            .background(Color.white)
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
            .padding(.horizontal, 16)

            Spacer()

            // 主控制按钮
            Button(action: { viewModel.toggleRunning() }) {
                HStack(spacing: 6) {
                    Image(systemName: viewModel.isRunning ? "stop.fill" : "play.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text(viewModel.isRunning ? "停止截屏" : "开始截屏")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(LinearGradient(
                            colors: viewModel.isRunning
                                ? [AppTheme.stopRed, Color(red: 0.839, green: 0.243, blue: 0.298)]
                                : [AppTheme.mistBlue, AppTheme.skyBlue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                )
                .shadow(
                    color: viewModel.isRunning
                        ? AppTheme.stopRed.opacity(0.25)
                        : AppTheme.mistBlue.opacity(0.25),
                    radius: 8, x: 0, y: 4
                )
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.sidebarBg)
    }
}

// 状态行组件
struct StatusRow: View {
    let icon: String
    let iconColor: Color
    var iconSize: CGFloat = 14
    let label: String
    let value: String

    var body: some View {
        HStack {
            Label {
                Text(label)
                    .foregroundStyle(AppTheme.textSecondary)
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(iconColor)
                    .font(.system(size: iconSize))
            }

            Spacer()

            Text(value)
                .fontWeight(.medium)
                .monospacedDigit()
                .foregroundStyle(AppTheme.textPrimary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 0)
    }
}

// 右侧 Feed 流
struct HistoryFeedView: View {
    @StateObject private var historyManager = ScreenshotHistoryManager.shared

    var body: some View {
        VStack(spacing: 0) {
            // 标题栏
            HStack {
                Text("截图历史")
                    .font(.title3)
                    .bold()
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                Text("共 \(historyManager.records.count) 张")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)

                if !historyManager.records.isEmpty {
                    Button(action: { historyManager.clearHistory() }) {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(AppTheme.stopRed.opacity(0.5))
                    .help("清空历史")
                }
            }
            .padding()
            .background(Color.white.opacity(0.3))

            Divider()
                .overlay(AppTheme.border)

            // Feed 内容
            if historyManager.records.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 60))
                        .foregroundStyle(AppTheme.textMuted.opacity(0.4))

                    Text("还没有截图")
                        .font(.title3)
                        .foregroundStyle(AppTheme.textSecondary)

                    Text("点击「开始截屏」后，这里会显示截图历史")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(historyManager.records) { record in
                        ScreenshotRow(record: record, historyManager: historyManager)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 5, leading: 12, bottom: 5, trailing: 12))
                            .listRowBackground(Color.clear)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .background(AppTheme.contentBg)
    }
}

// 截图行
struct ScreenshotRow: View {
    let record: ScreenshotRecord
    let historyManager: ScreenshotHistoryManager

    @State private var thumbnail: NSImage?
    @State private var isHovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 状态条
            HStack {
                if record.isLocked {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(AppTheme.textMuted)
                        .font(.caption)
                    Text("锁屏")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(AppTheme.textMuted)
                } else {
                    switch record.analysisStatus {
                    case .analyzing:
                        ProgressView()
                            .scaleEffect(0.6)
                            .frame(width: 16, height: 16)
                        Text("正在分析...")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    case .failed:
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(AppTheme.failText)
                            .font(.caption)
                        if let errorMessage = record.errorMessage {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundStyle(AppTheme.failText)
                                .lineLimit(1)
                        } else {
                            Text("分析失败")
                                .font(.caption)
                                .foregroundStyle(AppTheme.failText)
                        }
                    case .success:
                        Image(systemName: "brain.head.profile")
                            .foregroundStyle(AppTheme.successText)
                            .font(.caption)
                        if let description = record.activityDescription {
                            Text(description)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundStyle(AppTheme.successText)
                        } else {
                            Text("分析完成")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.successText)
                        }
                    case .pending:
                        Image(systemName: "questionmark.circle")
                            .foregroundStyle(AppTheme.textMuted)
                            .font(.caption)
                        Text("等待分析...")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textMuted)
                    }
                }

                Spacer()

                if !record.isLocked && record.analysisStatus != .analyzing {
                    Button(action: {
                        NotificationCenter.default.post(
                            name: .reanalyzeRecord,
                            object: record
                        )
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption)
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(AppTheme.paleTeal)
                    .help("重新分析")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(statusBarColor(for: record))

            if record.isLocked {
                // 锁屏记录
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(AppTheme.mutedBg)
                        Image(systemName: "lock.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(AppTheme.paleTeal.opacity(0.5))
                    }
                    .frame(width: 148, height: 92)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: "clock")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.mistBlue)
                            Text(record.relativeTime)
                                .font(.caption)
                                .foregroundStyle(AppTheme.mistBlue)
                        }
                        Text(record.formattedTime)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textMuted)
                    }
                    Spacer()
                }
                .padding(12)
            } else {
                // 正常截图记录
                HStack(spacing: 12) {
                    // 缩略图
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(LinearGradient(
                                colors: [AppTheme.thumbBgLight, AppTheme.thumbBgDark],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))

                        if let thumbnail = thumbnail {
                            Image(nsImage: thumbnail)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 148, height: 92)
                                .clipped()
                                .cornerRadius(8)
                        } else {
                            ProgressView()
                                .scaleEffect(0.7)
                        }

                        // 悬停遮罩
                        if isHovering {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.black.opacity(0.4))

                            HStack(spacing: 12) {
                                Button(action: { historyManager.openImage(record) }) {
                                    Image(systemName: "eye.fill")
                                        .font(.title3)
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.plain)

                                Button(action: { historyManager.openInFinder(record) }) {
                                    Image(systemName: "folder.fill")
                                        .font(.title3)
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .frame(width: 148, height: 92)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(AppTheme.border.opacity(0.5), lineWidth: 1)
                    )
                    .onHover { hovering in
                        isHovering = hovering
                    }
                    .onTapGesture {
                        historyManager.openImage(record)
                    }

                    // 信息区
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: "clock")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.mistBlue)
                            Text(record.relativeTime)
                                .font(.caption)
                                .foregroundStyle(AppTheme.mistBlue)
                        }

                        Text(record.formattedTime)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textMuted)

                        Text(record.filename)
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(AppTheme.textFaint)
                            .lineLimit(1)
                            .truncationMode(.middle)

                        Spacer()

                        // 操作按钮
                        HStack(spacing: 6) {
                            Button(action: { historyManager.openImage(record) }) {
                                Label("查看", systemImage: "eye")
                                    .font(.caption)
                            }
                            .buttonStyle(.bordered)
                            .tint(AppTheme.buttonText)
                            .controlSize(.small)

                            Button(action: { historyManager.openInFinder(record) }) {
                                Label("定位", systemImage: "folder")
                                    .font(.caption)
                            }
                            .buttonStyle(.bordered)
                            .tint(AppTheme.buttonText)
                            .controlSize(.small)
                        }
                    }

                    Spacer()
                }
                .padding(12)
            }
        }
        .background(AppTheme.cardBg)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .onAppear {
            if !record.isLocked {
                loadThumbnail()
            }
        }
    }

    private func loadThumbnail() {
        Task {
            guard let image = NSImage(contentsOf: record.fileURL) else { return }

            let targetSize = NSSize(width: 320, height: 200)
            let thumbnailImage = NSImage(size: targetSize)

            thumbnailImage.lockFocus()
            image.draw(in: NSRect(origin: .zero, size: targetSize),
                      from: NSRect(origin: .zero, size: image.size),
                      operation: .sourceOver,
                      fraction: 1.0)
            thumbnailImage.unlockFocus()

            await MainActor.run {
                self.thumbnail = thumbnailImage
            }
        }
    }

    private func statusBarColor(for record: ScreenshotRecord) -> Color {
        if record.isLocked {
            return AppTheme.mutedBg
        }
        switch record.analysisStatus {
        case .success:
            return AppTheme.skyBlue.opacity(0.12)
        case .failed:
            return AppTheme.failBg
        case .analyzing, .pending:
            return AppTheme.mutedBg
        }
    }
}

#Preview {
    ContentView()
}
