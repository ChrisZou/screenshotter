package main

import (
	"log"
	"net/http"
	"os"
	"screenshot-server/database"
	"screenshot-server/handlers"
	"strings"

	"github.com/gin-gonic/gin"
)

func main() {
	// 设置日志格式
	log.SetFlags(log.LstdFlags | log.Lshortfile)

	// 初始化数据库
	if err := database.Init(); err != nil {
		log.Fatalf("Failed to initialize database: %v", err)
	}

	// 设置 Gin 模式
	ginMode := os.Getenv("GIN_MODE")
	if ginMode == "" {
		ginMode = gin.ReleaseMode
	}
	gin.SetMode(ginMode)

	// 创建路由
	r := gin.New()
	r.Use(gin.Logger())
	r.Use(gin.Recovery())

	// CORS 中间件
	r.Use(func(c *gin.Context) {
		c.Writer.Header().Set("Access-Control-Allow-Origin", "*")
		c.Writer.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		c.Writer.Header().Set("Access-Control-Allow-Headers", "Content-Type, Authorization")

		if c.Request.Method == "OPTIONS" {
			c.AbortWithStatus(204)
			return
		}

		c.Next()
	})

	// 健康检查
	r.GET("/health", func(c *gin.Context) {
		c.JSON(200, gin.H{
			"status":  "ok",
			"service": "screenshot-server",
		})
	})

	// 创建处理器
	screenshotHandler := handlers.NewScreenshotHandler()

	// Token 认证中间件
	authToken := os.Getenv("AUTH_TOKEN")
	authMiddleware := func(c *gin.Context) {
		if authToken == "" {
			c.Next()
			return
		}

		// 支持 Header 或 URL 参数传 token
		token := ""
		if header := c.GetHeader("Authorization"); header != "" {
			token = strings.TrimPrefix(header, "Bearer ")
		} else {
			token = c.Query("token")
		}

		if token != authToken {
			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "Invalid token"})
			return
		}

		c.Next()
	}

	// API 路由组
	api := r.Group("/api")
	api.Use(authMiddleware)
	{
		// 截图记录相关
		screenshots := api.Group("/activities")
		{
			screenshots.GET("", screenshotHandler.GetAll)
			screenshots.POST("", screenshotHandler.Create)
			screenshots.POST("/batch", screenshotHandler.BatchCreate)
			screenshots.GET("/stats", screenshotHandler.GetStats)
			screenshots.GET("/:id", screenshotHandler.GetByID)
			screenshots.PUT("/:id", screenshotHandler.Update)
			screenshots.DELETE("/:id", screenshotHandler.Delete)
		}
	}

	// 获取端口
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	log.Printf("Server starting on port %s", port)
	if err := r.Run(":" + port); err != nil {
		log.Fatalf("Failed to start server: %v", err)
	}
}
