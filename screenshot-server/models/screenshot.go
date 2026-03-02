package models

import (
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"
)

// AnalysisStatus 分析状态
type AnalysisStatus string

const (
	StatusPending   AnalysisStatus = "pending"
	StatusAnalyzing AnalysisStatus = "analyzing"
	StatusSuccess   AnalysisStatus = "success"
	StatusFailed    AnalysisStatus = "failed"
)

// Screenshot 截图记录模型（只保存元数据，不保存图片）
type Screenshot struct {
	ID                  string         `json:"id" gorm:"primaryKey;type:uuid"`
	Filename            string         `json:"filename" gorm:"not null"`
	Path                string         `json:"path"`                      // 本地路径（仅参考）
	Timestamp           time.Time      `json:"timestamp" gorm:"not null;index"`
	DisplayID           uint32         `json:"displayID"`
	ActivityDescription string         `json:"activityDescription"`       // AI 分析结果
	AnalysisStatus      AnalysisStatus `json:"analysisStatus" gorm:"default:'pending'"`
	ErrorMessage        string         `json:"errorMessage"`              // 错误信息
	CreatedAt           time.Time      `json:"createdAt"`
	UpdatedAt           time.Time      `json:"updatedAt"`
}

// BeforeCreate 创建前自动生成 UUID
func (s *Screenshot) BeforeCreate(tx *gorm.DB) error {
	if s.ID == "" {
		s.ID = uuid.New().String()
	}
	return nil
}

// CreateScreenshotRequest 创建请求
type CreateScreenshotRequest struct {
	ID                  string         `json:"id" binding:"required"`
	Filename            string         `json:"filename"`
	Path                string         `json:"path"`
	Timestamp           time.Time      `json:"timestamp" binding:"required"`
	DisplayID           uint32         `json:"displayID"`
	ActivityDescription string         `json:"activityDescription"`
	AnalysisStatus      AnalysisStatus `json:"analysisStatus"`
	ErrorMessage        string         `json:"errorMessage"`
}

// UpdateScreenshotRequest 更新请求
type UpdateScreenshotRequest struct {
	ActivityDescription string         `json:"activityDescription"`
	AnalysisStatus      AnalysisStatus `json:"analysisStatus"`
	ErrorMessage        string         `json:"errorMessage"`
}

// ScreenshotResponse 响应结构（精简版，只保留时间戳和活动描述）
type ScreenshotResponse struct {
	Timestamp           time.Time `json:"timestamp"`
	ActivityDescription string    `json:"activityDescription"`
}

// ToResponse 转换为响应格式
func (s *Screenshot) ToResponse() ScreenshotResponse {
	return ScreenshotResponse{
		Timestamp:           s.Timestamp,
		ActivityDescription: s.ActivityDescription,
	}
}
