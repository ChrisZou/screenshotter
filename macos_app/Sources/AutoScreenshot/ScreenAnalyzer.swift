import Foundation
import AppKit
import Vision

// 屏幕活动分析器
@MainActor
class ScreenAnalyzer {
    
    /// 分析截图内容，猜测用户正在做什么
    static func analyze(imagePath: String) async -> String {
        guard let image = NSImage(contentsOfFile: imagePath),
              let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return "无法读取截图"
        }
        
        // 获取当前前台应用信息
        let frontApp = NSWorkspace.shared.frontmostApplication
        let appName = frontApp?.localizedName ?? "未知应用"
        
        // 尝试进行文本识别
        let textRecognizer = TextRecognizer()
        let recognizedText = await textRecognizer.recognize(in: cgImage)
        
        // 根据应用和文本内容生成描述
        let description = generateDescription(appName: appName, text: recognizedText)
        
        // 确保不会返回空字符串
        return description.isEmpty ? "在使用 \(appName)" : description
    }
    
    /// 根据应用和文本生成活动描述
    private static func generateDescription(appName: String, text: String) -> String {
        let lowerApp = appName.lowercased()
        let lowerText = text.lowercased()
        
        // 浏览器相关
        if lowerApp.contains("safari") || lowerApp.contains("chrome") || 
           lowerApp.contains("edge") || lowerApp.contains("firefox") {
            if lowerText.contains("github") || lowerText.contains("git") {
                return "在浏览器中查看代码仓库"
            } else if lowerText.contains("stackoverflow") || lowerText.contains("stack overflow") {
                return "在 Stack Overflow 查找技术问题"
            } else if lowerText.contains("youtube") || lowerText.contains("bilibili") {
                return "在观看视频内容"
            } else if lowerText.contains("mail") || lowerText.contains("gmail") || lowerText.contains("邮件") {
                return "在处理邮件"
            } else if lowerText.contains("news") || lowerText.contains("新闻") {
                return "在阅读新闻"
            } else if lowerText.contains("shopping") || lowerText.contains("淘宝") || lowerText.contains("京东") || lowerText.contains("amazon") {
                return "在浏览购物网站"
            } else if lowerText.contains("docs.google") || lowerText.contains("文档") || lowerText.contains("document") {
                return "在编辑在线文档"
            } else if lowerText.contains("translate") || lowerText.contains("翻译") {
                return "在使用翻译工具"
            }
            return "在浏览器中浏览网页"
        }
        
        // 代码编辑器
        if lowerApp.contains("xcode") || lowerApp.contains("vscode") || 
           lowerApp.contains("code") || lowerApp.contains("intellij") ||
           lowerApp.contains("pycharm") || lowerApp.contains("android studio") {
            if lowerText.contains("debug") || lowerText.contains("断点") {
                return "在调试代码"
            } else if lowerText.contains("terminal") || lowerText.contains("console") {
                return "在查看控制台输出"
            } else if lowerText.contains("import") || lowerText.contains("package") || lowerText.contains("依赖") {
                return "在管理项目依赖"
            }
            return "在编写代码"
        }
        
        // 终端
        if lowerApp.contains("terminal") || lowerApp.contains("iterm") || 
           lowerApp.contains("warp") || lowerApp.contains("kitty") {
            if lowerText.contains("git") {
                return "在使用 Git 命令"
            } else if lowerText.contains("ssh") {
                return "在连接远程服务器"
            } else if lowerText.contains("docker") || lowerText.contains("kubectl") {
                return "在管理容器"
            } else if lowerText.contains("npm") || lowerText.contains("pip") || lowerText.contains("brew") {
                return "在安装依赖包"
            } else if lowerText.contains("build") || lowerText.contains("compile") || lowerText.contains("make") {
                return "在编译项目"
            } else if lowerText.contains("test") || lowerText.contains("pytest") {
                return "在运行测试"
            }
            return "在使用终端"
        }
        
        // 设计工具
        if lowerApp.contains("figma") || lowerApp.contains("sketch") || 
           lowerApp.contains("photoshop") || lowerApp.contains("illustrator") {
            return "在进行设计工作"
        }
        
        // 通讯工具
        if lowerApp.contains("wechat") || lowerApp.contains("微信") ||
           lowerApp.contains("slack") || lowerApp.contains("teams") ||
           lowerApp.contains("telegram") || lowerApp.contains("discord") {
            return "在聊天通讯"
        }
        
        // 视频会议
        if lowerApp.contains("zoom") || lowerApp.contains("teams") || 
           lowerApp.contains("meet") || lowerApp.contains("腾讯会议") ||
           lowerApp.contains("钉钉") {
            return "在参加视频会议"
        }
        
        // 音乐/视频
        if lowerApp.contains("music") || lowerApp.contains("spotify") ||
           lowerApp.contains("netflix") || lowerApp.contains("youtube") ||
           lowerApp.contains("bilibili") || lowerApp.contains("播放器") {
            return "在听音乐或看视频"
        }
        
        // 邮件客户端
        if lowerApp.contains("mail") || lowerApp.contains("outlook") ||
           lowerApp.contains("spark") || lowerApp.contains("邮件") {
            return "在处理邮件"
        }
        
        // 笔记应用
        if lowerApp.contains("notes") || lowerApp.contains("notion") ||
           lowerApp.contains("bear") || lowerApp.contains("obsidian") ||
           lowerApp.contains("语雀") || lowerApp.contains("石墨") {
            return "在记录笔记"
        }
        
        // 数据库工具
        if lowerApp.contains("datagrip") || lowerApp.contains("tableplus") ||
           lowerApp.contains("sequel") || lowerApp.contains("dbeaver") {
            return "在管理数据库"
        }
        
        // API 工具
        if lowerApp.contains("postman") || lowerApp.contains("insomnia") ||
           lowerApp.contains("apifox") || lowerApp.contains("hoppscotch") {
            return "在调试 API 接口"
        }
        
        // 文件管理
        if lowerApp.contains("finder") || lowerApp.contains("访达") {
            return "在管理文件"
        }
        
        // 系统设置
        if lowerApp.contains("settings") || lowerApp.contains("系统设置") ||
           lowerApp.contains("preferences") {
            return "在调整系统设置"
        }
        
        // 默认描述
        return "在使用 \(appName)"
    }
}

// 文本识别器
@MainActor
private class TextRecognizer {
    func recognize(in cgImage: CGImage) async -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .fast
        request.usesLanguageCorrection = false
        
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        
        do {
            try handler.perform([request])
            
            guard let observations = request.results else {
                return ""
            }
            
            let text = observations.compactMap { observation in
                observation.topCandidates(1).first?.string
            }.joined(separator: " ")
            
            return text.lowercased()
        } catch {
            return ""
        }
    }
}
