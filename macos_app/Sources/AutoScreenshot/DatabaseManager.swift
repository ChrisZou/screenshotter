import Foundation
import SQLite3

/// SQLite 数据库管理器
@MainActor
class DatabaseManager {
    static let shared = DatabaseManager()
    
    nonisolated(unsafe) private var db: OpaquePointer?
    private let dbPath: String
    
    init() {
        // 数据库文件保存在应用支持目录
        let fileManager = FileManager.default
        let appSupportURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appFolder = appSupportURL.appendingPathComponent("AutoScreenshot")
        
        // 创建目录
        try? fileManager.createDirectory(at: appFolder, withIntermediateDirectories: true)
        
        dbPath = appFolder.appendingPathComponent("screenshots_v2.db").path
        
        // 打开数据库
        if sqlite3_open(dbPath, &db) == SQLITE_OK {
            createTable()
        }
    }
    
    deinit {
        sqlite3_close(db)
    }
    
    /// 创建表结构
    private func createTable() {
        let createSQL = """
            CREATE TABLE IF NOT EXISTS screenshots (
                id TEXT PRIMARY KEY,
                filename TEXT NOT NULL,
                path TEXT NOT NULL,
                timestamp REAL NOT NULL,
                displayID INTEGER NOT NULL,
                activityDescription TEXT,
                analysisStatus TEXT NOT NULL DEFAULT 'pending',
                errorMessage TEXT,
                isLocked INTEGER NOT NULL DEFAULT 0
            );
            CREATE INDEX IF NOT EXISTS idx_timestamp ON screenshots(timestamp DESC);
        """

        executeSQL(createSQL)

        // 兼容旧表：添加 isLocked 列（如果不存在）
        executeSQL("ALTER TABLE screenshots ADD COLUMN isLocked INTEGER NOT NULL DEFAULT 0;")
    }
    
    /// 执行 SQL
    @discardableResult
    private func executeSQL(_ sql: String) -> Bool {
        var errorMessage: UnsafeMutablePointer<CChar>?
        let result = sqlite3_exec(db, sql, nil, nil, &errorMessage)
        
        if result != SQLITE_OK {
            sqlite3_free(errorMessage)
            return false
        }
        return true
    }
    
    /// 添加记录
    func insert(record: ScreenshotRecord) -> Bool {
        let sql = """
            INSERT OR REPLACE INTO screenshots
            (id, filename, path, timestamp, displayID, activityDescription, analysisStatus, errorMessage, isLocked)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
        """

        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            return false
        }

        // 绑定参数
        sqlite3_bind_text(statement, 1, (record.id.uuidString as NSString).utf8String, -1, nil)
        sqlite3_bind_text(statement, 2, (record.filename as NSString).utf8String, -1, nil)
        sqlite3_bind_text(statement, 3, (record.path as NSString).utf8String, -1, nil)
        sqlite3_bind_double(statement, 4, record.timestamp.timeIntervalSince1970)
        sqlite3_bind_int(statement, 5, Int32(record.displayID))
        sqlite3_bind_text(statement, 6, (record.activityDescription as NSString?)?.utf8String, -1, nil)
        sqlite3_bind_text(statement, 7, (record.analysisStatus.rawValue as NSString).utf8String, -1, nil)
        sqlite3_bind_text(statement, 8, (record.errorMessage as NSString?)?.utf8String, -1, nil)
        sqlite3_bind_int(statement, 9, record.isLocked ? 1 : 0)
        
        let result = sqlite3_step(statement)
        sqlite3_finalize(statement)
        
        return result == SQLITE_DONE
    }
    
    /// 更新分析成功
    func updateSuccess(id: UUID, description: String) -> Bool {
        let sql = """
            UPDATE screenshots 
            SET activityDescription = ?, analysisStatus = 'success', errorMessage = NULL
            WHERE id = ?;
        """
        
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            return false
        }
        
        sqlite3_bind_text(statement, 1, (description as NSString).utf8String, -1, nil)
        sqlite3_bind_text(statement, 2, (id.uuidString as NSString).utf8String, -1, nil)
        
        let result = sqlite3_step(statement)
        sqlite3_finalize(statement)
        
        return result == SQLITE_DONE
    }
    
    /// 更新分析失败
    func updateFailed(id: UUID, error: String) -> Bool {
        let sql = """
            UPDATE screenshots 
            SET analysisStatus = 'failed', errorMessage = ?, activityDescription = NULL
            WHERE id = ?;
        """
        
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            return false
        }
        
        sqlite3_bind_text(statement, 1, (error as NSString).utf8String, -1, nil)
        sqlite3_bind_text(statement, 2, (id.uuidString as NSString).utf8String, -1, nil)
        
        let result = sqlite3_step(statement)
        sqlite3_finalize(statement)
        
        return result == SQLITE_DONE
    }
    
    /// 设置分析中状态
    func setAnalyzing(id: UUID) -> Bool {
        let sql = "UPDATE screenshots SET analysisStatus = 'analyzing', errorMessage = NULL WHERE id = ?;"
        
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            return false
        }
        
        sqlite3_bind_text(statement, 1, (id.uuidString as NSString).utf8String, -1, nil)
        
        let result = sqlite3_step(statement)
        sqlite3_finalize(statement)
        
        return result == SQLITE_DONE
    }
    
    /// 获取所有记录
    func fetchAll() -> [ScreenshotRecord] {
        let sql = "SELECT * FROM screenshots ORDER BY timestamp DESC LIMIT 100;"
        
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            return []
        }
        
        var records: [ScreenshotRecord] = []
        
        while sqlite3_step(statement) == SQLITE_ROW {
            if let record = parseRecord(statement: statement!) {
                records.append(record)
            }
        }
        
        sqlite3_finalize(statement)
        return records
    }
    
    /// 获取需要重新分析的记录（pending 或 failed）
    func fetchFailedOrPending() -> [ScreenshotRecord] {
        let sql = """
            SELECT * FROM screenshots 
            WHERE analysisStatus IN ('pending', 'failed') 
            ORDER BY timestamp DESC;
        """
        
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            return []
        }
        
        var records: [ScreenshotRecord] = []
        
        while sqlite3_step(statement) == SQLITE_ROW {
            if let record = parseRecord(statement: statement!) {
                records.append(record)
            }
        }
        
        sqlite3_finalize(statement)
        return records
    }
    
    /// 删除记录
    func delete(id: UUID) -> Bool {
        let sql = "DELETE FROM screenshots WHERE id = ?;"
        
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            return false
        }
        
        sqlite3_bind_text(statement, 1, (id.uuidString as NSString).utf8String, -1, nil)
        
        let result = sqlite3_step(statement)
        sqlite3_finalize(statement)
        
        return result == SQLITE_DONE
    }
    
    /// 清空所有记录
    func clearAll() -> Bool {
        return executeSQL("DELETE FROM screenshots;")
    }
    
    /// 解析记录
    private func parseRecord(statement: OpaquePointer) -> ScreenshotRecord? {
        guard let idString = sqlite3_column_text(statement, 0).map({ String(cString: $0) }),
              let id = UUID(uuidString: idString),
              let filename = sqlite3_column_text(statement, 1).map({ String(cString: $0) }),
              let path = sqlite3_column_text(statement, 2).map({ String(cString: $0) }) else {
            return nil
        }
        
        let timestamp = Date(timeIntervalSince1970: sqlite3_column_double(statement, 3))
        let displayID = UInt32(sqlite3_column_int(statement, 4))
        
        let description = sqlite3_column_text(statement, 5).map { String(cString: $0) }
        
        // 解析 analysisStatus
        let statusString = sqlite3_column_text(statement, 6).map { String(cString: $0) } ?? "pending"
        let analysisStatus = AnalysisStatus(rawValue: statusString) ?? .pending
        
        let errorMessage = sqlite3_column_text(statement, 7).map { String(cString: $0) }
        let isLocked = sqlite3_column_int(statement, 8) != 0

        return ScreenshotRecord(
            id: id,
            filename: filename,
            path: path,
            timestamp: timestamp,
            displayID: displayID,
            activityDescription: description,
            analysisStatus: analysisStatus,
            errorMessage: errorMessage,
            isLocked: isLocked
        )
    }
    
    /// 数据库文件路径
    var databasePath: String {
        dbPath
    }
}
