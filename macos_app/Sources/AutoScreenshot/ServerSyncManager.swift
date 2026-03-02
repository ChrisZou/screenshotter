import Foundation

/// 服务器同步管理器
@MainActor
class ServerSyncManager {
    static let shared = ServerSyncManager()

    /// 服务器基础 URL（每次动态读取，确保设置后立即生效）
    private var baseURL: String {
        UserDefaults.standard.string(forKey: "serverBaseURL") ?? ""
    }

    /// 认证 Token（每次动态读取，确保设置后立即生效）
    private var authToken: String {
        UserDefaults.standard.string(forKey: "serverAuthToken") ?? ""
    }

    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 30
        self.session = URLSession(configuration: config)
    }

    /// 是否已配置服务器
    var isConfigured: Bool {
        !baseURL.isEmpty
    }

    /// 同步单条记录到服务器
    func syncRecord(_ record: ScreenshotRecord) async {
        guard isConfigured else {
            return
        }

        guard let url = URL(string: "\(baseURL)/api/activities") else {
            return
        }

        // 构建请求体（使用本地时区）
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.timeZone = TimeZone.current
        let requestBody: [String: Any] = [
            "id": record.id.uuidString,
            "filename": record.filename,
            "path": record.path,
            "timestamp": dateFormatter.string(from: record.timestamp),
            "displayID": record.displayID,
            "activityDescription": record.activityDescription ?? "",
            "analysisStatus": record.analysisStatus.rawValue,
            "errorMessage": record.errorMessage ?? ""
        ]

        guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !authToken.isEmpty {
            request.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = jsonData

        do {
            let (_, _) = try await session.data(for: request)
        } catch {
            // 网络错误，静默忽略
        }
    }

    /// 批量同步记录（用于后续扩展）
    func syncRecords(_ records: [ScreenshotRecord]) async {
        guard isConfigured else {
            return
        }

        guard let url = URL(string: "\(baseURL)/api/activities/batch") else {
            return
        }

        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.timeZone = TimeZone.current
        let requests = records.map { record in
            return [
                "id": record.id.uuidString,
                "filename": record.filename,
                "path": record.path,
                "timestamp": dateFormatter.string(from: record.timestamp),
                "displayID": record.displayID,
                "activityDescription": record.activityDescription ?? "",
                "analysisStatus": record.analysisStatus.rawValue,
                "errorMessage": record.errorMessage ?? ""
            ]
        }

        guard let jsonData = try? JSONSerialization.data(withJSONObject: requests) else {
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !authToken.isEmpty {
            request.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = jsonData

        do {
            let (_, _) = try await session.data(for: request)
        } catch {
            // 网络错误，静默忽略
        }
    }

    /// 设置服务器地址
    func setBaseURL(_ url: String) {
        UserDefaults.standard.set(url, forKey: "serverBaseURL")
    }

    /// 设置认证 Token
    func setAuthToken(_ token: String) {
        UserDefaults.standard.set(token, forKey: "serverAuthToken")
    }
}
