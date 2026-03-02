package handlers

import (
	"fmt"
	"net/http"
	"screenshot-server/database"
	"screenshot-server/models"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"
)

// ScreenshotHandler 截图处理器
type ScreenshotHandler struct{}

// NewScreenshotHandler 创建处理器
func NewScreenshotHandler() *ScreenshotHandler {
	return &ScreenshotHandler{}
}

// Create 创建截图记录
func (h *ScreenshotHandler) Create(c *gin.Context) {
	var req models.CreateScreenshotRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"error":   "Invalid request body",
			"details": err.Error(),
		})
		return
	}

	// 检查是否已存在
	var existing models.Screenshot
	result := database.GetDB().Where("id = ?", req.ID).First(&existing)
	if result.Error == nil {
		// 已存在，更新
		existing.Filename = req.Filename
		existing.Path = req.Path
		existing.Timestamp = req.Timestamp
		existing.DisplayID = req.DisplayID
		existing.ActivityDescription = req.ActivityDescription
		existing.AnalysisStatus = req.AnalysisStatus
		existing.ErrorMessage = req.ErrorMessage

		if err := database.GetDB().Save(&existing).Error; err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update screenshot"})
			return
		}

		c.JSON(http.StatusOK, gin.H{
			"message":   "Screenshot updated",
			"data":      existing.ToResponse(),
			"is_update": true,
		})
		return
	}

	// 创建新记录
	screenshot := models.Screenshot{
		ID:                  req.ID,
		Filename:            req.Filename,
		Path:                req.Path,
		Timestamp:           req.Timestamp,
		DisplayID:           req.DisplayID,
		ActivityDescription: req.ActivityDescription,
		AnalysisStatus:      req.AnalysisStatus,
		ErrorMessage:        req.ErrorMessage,
	}

	if err := database.GetDB().Create(&screenshot).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create screenshot"})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"message": "Screenshot created",
		"data":    screenshot.ToResponse(),
	})
}

// GetAll 获取所有截图记录
func (h *ScreenshotHandler) GetAll(c *gin.Context) {
	var screenshots []models.Screenshot

	// 支持分页
	limit := 120
	offset := 0

	if err := database.GetDB().
		Order("timestamp DESC").
		Limit(limit).
		Offset(offset).
		Find(&screenshots).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to fetch screenshots"})
		return
	}

	// 转换为响应格式
	responses := make([]models.ScreenshotResponse, len(screenshots))
	for i, s := range screenshots {
		responses[i] = s.ToResponse()
	}

	c.JSON(http.StatusOK, gin.H{
		"data":  responses,
		"count": len(responses),
	})
}

// GetByID 获取单个截图记录
func (h *ScreenshotHandler) GetByID(c *gin.Context) {
	id := c.Param("id")

	var screenshot models.Screenshot
	if err := database.GetDB().Where("id = ?", id).First(&screenshot).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Screenshot not found"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"data": screenshot.ToResponse(),
	})
}

// Update 更新截图记录
func (h *ScreenshotHandler) Update(c *gin.Context) {
	id := c.Param("id")

	var req models.UpdateScreenshotRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	var screenshot models.Screenshot
	if err := database.GetDB().Where("id = ?", id).First(&screenshot).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Screenshot not found"})
		return
	}

	// 更新字段
	if req.ActivityDescription != "" {
		screenshot.ActivityDescription = req.ActivityDescription
	}
	if req.AnalysisStatus != "" {
		screenshot.AnalysisStatus = req.AnalysisStatus
	}
	screenshot.ErrorMessage = req.ErrorMessage

	if err := database.GetDB().Save(&screenshot).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update screenshot"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message": "Screenshot updated",
		"data":    screenshot.ToResponse(),
	})
}

// Delete 删除截图记录
func (h *ScreenshotHandler) Delete(c *gin.Context) {
	id := c.Param("id")

	result := database.GetDB().Where("id = ?", id).Delete(&models.Screenshot{})
	if result.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to delete screenshot"})
		return
	}

	if result.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Screenshot not found"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message": "Screenshot deleted",
	})
}

// GetStats 获取统计信息
func (h *ScreenshotHandler) GetStats(c *gin.Context) {
	var totalCount int64
	var successCount int64
	var failedCount int64
	var pendingCount int64

	db := database.GetDB()

	db.Model(&models.Screenshot{}).Count(&totalCount)
	db.Model(&models.Screenshot{}).Where("analysis_status = ?", models.StatusSuccess).Count(&successCount)
	db.Model(&models.Screenshot{}).Where("analysis_status = ?", models.StatusFailed).Count(&failedCount)
	db.Model(&models.Screenshot{}).Where("analysis_status IN ?", []models.AnalysisStatus{models.StatusPending, models.StatusAnalyzing}).Count(&pendingCount)

	c.JSON(http.StatusOK, gin.H{
		"total":   totalCount,
		"success": successCount,
		"failed":  failedCount,
		"pending": pendingCount,
	})
}

// BatchCreate 批量创建截图记录
func (h *ScreenshotHandler) BatchCreate(c *gin.Context) {
	var requests []models.CreateScreenshotRequest
	if err := c.ShouldBindJSON(&requests); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	screenshots := make([]models.Screenshot, len(requests))
	for i, req := range requests {
		screenshots[i] = models.Screenshot{
			ID:                  req.ID,
			Filename:            req.Filename,
			Path:                req.Path,
			Timestamp:           req.Timestamp,
			DisplayID:           req.DisplayID,
			ActivityDescription: req.ActivityDescription,
			AnalysisStatus:      req.AnalysisStatus,
			ErrorMessage:        req.ErrorMessage,
		}
	}

	// 使用事务批量插入
	db := database.GetDB()
	created := 0
	skipped := 0

	err := db.Transaction(func(tx *gorm.DB) error {
		for _, screenshot := range screenshots {
			// 检查是否已存在
			var existing models.Screenshot
			if err := tx.Where("id = ?", screenshot.ID).First(&existing).Error; err == nil {
				// 存在则更新
				existing.Filename = screenshot.Filename
				existing.Path = screenshot.Path
				existing.Timestamp = screenshot.Timestamp
				existing.DisplayID = screenshot.DisplayID
				existing.ActivityDescription = screenshot.ActivityDescription
				existing.AnalysisStatus = screenshot.AnalysisStatus
				existing.ErrorMessage = screenshot.ErrorMessage
				if err := tx.Save(&existing).Error; err != nil {
					return err
				}
				skipped++
				continue
			}
			// 不存在则创建
			if err := tx.Create(&screenshot).Error; err != nil {
				return err
			}
			created++
		}
		return nil
	})

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": fmt.Sprintf("Failed to create screenshots: %v", err)})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"message":  "Screenshots processed",
		"created":  created,
		"updated":  skipped,
		"received": len(requests),
	})
}
