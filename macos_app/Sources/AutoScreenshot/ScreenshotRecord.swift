import Foundation
import AppKit

// 定义通知名称
extension Notification.Name {
    static let reanalyzeRecord = Notification.Name("reanalyzeRecord")
}

// 分析状态枚举
enum AnalysisStatus: String, Codable {
    case pending    // 等待分析
    case analyzing  // 分析中
    case success    // 分析成功
    case failed     // 分析失败
}

struct ScreenshotRecord: Identifiable, Codable, Equatable {
    let id: UUID
    let filename: String
    let path: String
    let timestamp: Date
    let displayID: UInt32
    var activityDescription: String?  // AI 分析的活动描述
    var analysisStatus: AnalysisStatus = .pending  // 分析状态
    var errorMessage: String?  // 错误信息
    var isLocked: Bool = false  // 是否为锁屏记录
    
    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: timestamp)
    }
    
    var relativeTime: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: timestamp, relativeTo: Date())
    }
    
    var fileURL: URL {
        URL(fileURLWithPath: path)
    }
}

// 历史记录管理器 - 单例模式
@MainActor
class ScreenshotHistoryManager: ObservableObject {
    static let shared = ScreenshotHistoryManager()
    @Published var records: [ScreenshotRecord] = []
    
    private let db = DatabaseManager.shared
    
    init() {
        loadHistory()
    }
    
    func addRecord(filename: String, path: String, displayID: UInt32, isLocked: Bool = false) -> UUID {
        let record = ScreenshotRecord(
            id: UUID(),
            filename: filename,
            path: path,
            timestamp: Date(),
            displayID: displayID,
            activityDescription: nil,
            analysisStatus: .pending,
            errorMessage: nil,
            isLocked: isLocked
        )
        
        // 插入数据库
        if db.insert(record: record) {
            records.insert(record, at: 0)  // 新记录在前
            
            // 限制内存中的数量（数据库中保留所有）
            if records.count > 100 {
                records = Array(records.prefix(100))
            }
        }
        
        return record.id
    }
    
    /// 标记分析成功
    func markSuccess(for recordId: UUID, description: String) {
        let trimmedDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)

        // 检查是否为空
        if trimmedDescription.isEmpty {
            markFailed(for: recordId, error: "分析返回空内容")
            return
        }

        if db.updateSuccess(id: recordId, description: trimmedDescription) {
            if let index = records.firstIndex(where: { $0.id == recordId }) {
                records[index].activityDescription = trimmedDescription
                records[index].analysisStatus = .success
                records[index].errorMessage = nil

                // 同步到服务器（异步执行，不阻塞 UI）
                let record = records[index]
                Task {
                    await ServerSyncManager.shared.syncRecord(record)
                }

                // 分析成功后延迟1分钟删除本地截图文件
                let filePath = records[index].path
                DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 60) {
                    let fileManager = FileManager.default
                    if fileManager.fileExists(atPath: filePath) {
                        try? fileManager.removeItem(atPath: filePath)
                    }
                }
            }
        }
    }
    
    /// 标记分析失败
    func markFailed(for recordId: UUID, error: String) {
        if db.updateFailed(id: recordId, error: error) {
            if let index = records.firstIndex(where: { $0.id == recordId }) {
                records[index].activityDescription = nil
                records[index].analysisStatus = .failed
                records[index].errorMessage = error
            }
        }
    }
    
    /// 标记分析中
    func markAnalyzing(for recordId: UUID) {
        if db.setAnalyzing(id: recordId) {
            if let index = records.firstIndex(where: { $0.id == recordId }) {
                records[index].analysisStatus = .analyzing
                records[index].errorMessage = nil
            }
        }
    }
    
    /// 获取需要重新分析的记录
    var recordsNeedingReanalysis: [ScreenshotRecord] {
        records.filter { 
            ($0.analysisStatus == .pending || $0.analysisStatus == .failed) && 
            $0.analysisStatus != .analyzing 
        }
    }
    
    func deleteRecord(at indexSet: IndexSet) {
        for index in indexSet {
            let record = records[index]
            _ = db.delete(id: record.id)
        }
        records.remove(atOffsets: indexSet)
    }
    
    func clearHistory() {
        if db.clearAll() {
            records.removeAll()
        }
    }
    
    func loadHistory() {
        records = db.fetchAll()
    }
    
    func openInFinder(_ record: ScreenshotRecord) {
        NSWorkspace.shared.activateFileViewerSelecting([record.fileURL])
    }
    
    func openImage(_ record: ScreenshotRecord) {
        NSWorkspace.shared.open(record.fileURL)
    }
}
