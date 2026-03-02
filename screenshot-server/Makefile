.PHONY: build run stop clean logs dev deps

# 构建 Docker 镜像
build:
	docker-compose build

# 启动服务
run:
	docker-compose up -d

# 停止服务
stop:
	docker-compose down

# 查看日志
logs:
	docker-compose logs -f

# 清理数据
clean:
	docker-compose down -v
	rm -rf data/

# 本地开发运行
dev:
	go run main.go

# 安装依赖
deps:
	go mod download
	go mod tidy
