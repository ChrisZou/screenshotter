# Screenshot Server

Go + Gin + SQLite 实现的截图数据同步服务器，只保存元数据（不保存图片文件）。

## 功能特性

- 接收并存储截图元数据（ID、文件名、时间、分析结果等）
- SQLite 数据库存储
- RESTful API 设计
- 支持批量上传
- Docker 部署支持

## API 接口

### 基础信息
- `GET /health` - 健康检查

### 截图记录
| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/api/screenshots` | 获取所有截图 |
| POST | `/api/screenshots` | 创建截图记录 |
| POST | `/api/screenshots/batch` | 批量创建 |
| GET | `/api/screenshots/stats` | 获取统计 |
| GET | `/api/screenshots/:id` | 获取单个截图 |
| PUT | `/api/screenshots/:id` | 更新截图记录 |
| DELETE | `/api/screenshots/:id` | 删除截图 |

## 部署方法

### 方法一：使用 Docker Compose（推荐）

```bash
# 构建并启动
docker-compose up -d

# 查看日志
docker-compose logs -f

# 停止
docker-compose down
```

### 方法二：使用 Dockerfile

```bash
# 构建镜像
docker build -t screenshot-server .

# 运行容器
docker run -d \
  -p 8080:8080 \
  -v $(pwd)/data:/data \
  --name screenshot-server \
  screenshot-server
```

### 方法三：直接运行

```bash
# 安装依赖
go mod download

# 运行
go run main.go
```

## 环境变量

| 变量名 | 默认值 | 说明 |
|--------|--------|------|
| PORT | 8080 | 服务端口 |
| DATA_DIR | /data | 数据目录 |
| GIN_MODE | release | Gin 模式 (debug/release) |

## 数据模型

```json
{
  "id": "uuid",
  "filename": "screenshot_20240219_120000.png",
  "path": "/Users/xxx/Desktop/Screenshots/...",
  "timestamp": "2024-02-19T12:00:00Z",
  "displayID": 1,
  "activityDescription": "在编写代码",
  "analysisStatus": "success",
  "errorMessage": ""
}
```

**注意**：服务器只保存元数据，图片文件保留在本地 Mac 上。

## 客户端同步代码（Swift）

```swift
func syncToServer(record: ScreenshotRecord) {
    let url = URL(string: "http://your-server:8080/api/screenshots")!
    
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    
    let body: [String: Any] = [
        "id": record.id.uuidString,
        "filename": record.filename,
        "path": record.path,
        "timestamp": ISO8601DateFormatter().string(from: record.timestamp),
        "displayID": record.displayID,
        "activityDescription": record.activityDescription ?? "",
        "analysisStatus": record.analysisStatus.rawValue,
        "errorMessage": record.errorMessage ?? ""
    ]
    
    request.httpBody = try? JSONSerialization.data(withJSONObject: body)
    
    URLSession.shared.dataTask(with: request) { _, _, _ in }.resume()
}

// 批量同步
func batchSyncToServer(records: [ScreenshotRecord]) {
    let url = URL(string: "http://your-server:8080/api/screenshots/batch")!
    
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    
    let body = records.map { record in
        [
            "id": record.id.uuidString,
            "filename": record.filename,
            "path": record.path,
            "timestamp": ISO8601DateFormatter().string(from: record.timestamp),
            "displayID": record.displayID,
            "activityDescription": record.activityDescription ?? "",
            "analysisStatus": record.analysisStatus.rawValue,
            "errorMessage": record.errorMessage ?? ""
        ]
    }
    
    request.httpBody = try? JSONSerialization.data(withJSONObject: body)
    
    URLSession.shared.dataTask(with: request) { _, _, _ in }.resume()
}
```

## 备份数据

数据库文件位于 `/data/screenshots.db`，可以直接复制备份：

```bash
# 从 Docker 容器备份
docker cp screenshot-server:/data/screenshots.db ./backup.db

# 备份整个数据目录
cp -r data data-backup
```

## 与 macOS 应用配合使用

1. 在 macOS 截图应用中添加同步功能
2. 每次截图后自动或手动同步到服务器
3. 服务器只保存分析结果和元数据
4. 图片文件仍保留在本地 Mac 上
