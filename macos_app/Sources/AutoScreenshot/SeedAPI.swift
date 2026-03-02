import AppKit
import Foundation

// Seed 2.0 Lite API 客户端（火山方舟）
@MainActor
class SeedAPIClient {
  private let apiKey: String
  private let baseURL = "https://ark.cn-beijing.volces.com/api/v3/chat/completions"
  private let model = "doubao-seed-2-0-lite-260215"

  init() {
    // 从环境变量或 UserDefaults 读取 API Key
    if let envKey = ProcessInfo.processInfo.environment["ARK_API_KEY"] {
      self.apiKey = envKey
    } else if let savedKey = UserDefaults.standard.string(forKey: "arkApiKey"), !savedKey.isEmpty {
      self.apiKey = savedKey
    } else {
      self.apiKey = ""
    }
  }

  init(apiKey: String) {
    self.apiKey = apiKey
    UserDefaults.standard.set(apiKey, forKey: "arkApiKey")
  }

  var hasApiKey: Bool {
    !apiKey.isEmpty
  }

  /// 分析截图内容
  func analyzeScreenshot(imagePath: String) async throws -> String {
    guard !apiKey.isEmpty else {
      throw SeedError.noAPIKey
    }

    guard let imageData = FileManager.default.contents(atPath: imagePath) else {
      throw SeedError.invalidImage
    }

    let base64Image = imageData.base64EncodedString()

    let requestBody: [String: Any] = [
      "model": model,
      "messages": [
        [
          "role": "system",
          "content":
            "你是一个屏幕内容分析助手。根据用户提供的屏幕截图，简洁地描述用户当前正在做什么。只返回一句话描述，例如：\"在编写代码\"、\"在浏览网页\"、\"在写文档\"等。最多不超过20个字。",
        ],
        [
          "role": "user",
          "content": [
            [
              "type": "image_url",
              "image_url": [
                "url": "data:image/png;base64,\(base64Image)"
              ],
            ]
          ],
        ],
      ],
      "max_tokens": 1000,
    ]

    guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
      throw SeedError.invalidRequest
    }

    guard let url = URL(string: baseURL) else {
      throw SeedError.invalidURL
    }

    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
    request.httpBody = jsonData

    let config = URLSessionConfiguration.default
    config.timeoutIntervalForRequest = 30
    config.timeoutIntervalForResource = 30
    let session = URLSession(configuration: config)

    do {
      let (data, response) = try await session.data(for: request)

      guard let httpResponse = response as? HTTPURLResponse else {
        throw SeedError.networkError
      }

      guard httpResponse.statusCode == 200 else {
        let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
        throw SeedError.apiError(statusCode: httpResponse.statusCode, message: errorMessage)
      }

      guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
        throw SeedError.invalidResponse
      }

      if let errorObj = json["error"] as? [String: Any],
        let errorMessage = errorObj["message"] as? String
      {
        throw SeedError.apiError(statusCode: 200, message: errorMessage)
      }

      guard let choices = json["choices"] as? [[String: Any]],
        let firstChoice = choices.first,
        let message = firstChoice["message"] as? [String: Any]
      else {
        throw SeedError.invalidResponse
      }

      var content = message["content"] as? String ?? ""
      let reasoningContent = message["reasoning_content"] as? String

      if content.isEmpty, let reasoning = reasoningContent {
        let lines = reasoning.components(separatedBy: .newlines)
          .map { $0.trimmingCharacters(in: .whitespaces) }
          .filter { !$0.isEmpty }
        if let lastLine = lines.last, lastLine.count <= 30 {
          content = lastLine
        }
      }

      let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)

      guard !trimmedContent.isEmpty else {
        throw SeedError.invalidResponse
      }

      return trimmedContent

    } catch {
      throw error
    }
  }
}

enum SeedError: Error, LocalizedError {
  case noAPIKey
  case invalidImage
  case invalidURL
  case invalidRequest
  case networkError
  case apiError(statusCode: Int, message: String)
  case invalidResponse

  var errorDescription: String? {
    switch self {
    case .noAPIKey:
      return "未设置 Seed API Key"
    case .invalidImage:
      return "无法读取图片"
    case .invalidURL:
      return "无效的 URL"
    case .invalidRequest:
      return "请求构建失败"
    case .networkError:
      return "网络错误"
    case .apiError(let code, let message):
      return "API 错误 (\(code)): \(message)"
    case .invalidResponse:
      return "无法解析 API 响应"
    }
  }
}
