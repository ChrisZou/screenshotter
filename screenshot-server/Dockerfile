# 构建阶段
FROM golang:1.21-alpine AS builder

# 安装构建依赖
RUN apk add --no-cache gcc musl-dev sqlite-dev

WORKDIR /app

# 复制依赖文件
COPY go.mod go.sum ./
RUN go mod download

# 复制源码
COPY . .

# 构建应用
# Alpine(musl) 需要 _FILE_OFFSET_BITS=64 来支持 pread64/pwrite64
RUN CGO_ENABLED=1 GOOS=linux CGO_CFLAGS="-D_GNU_SOURCE -D_LARGEFILE64_SOURCE -O2" go build -a -installsuffix cgo -o main .

# 运行阶段
FROM alpine:latest

# 安装运行依赖
RUN apk --no-cache add ca-certificates sqlite-libs

WORKDIR /root/

# 从构建阶段复制二进制文件
COPY --from=builder /app/main .

# 创建数据目录
RUN mkdir -p /data

# 暴露端口
EXPOSE 8080

# 设置环境变量
ENV PORT=8080
ENV DATA_DIR=/data
ENV GIN_MODE=release

# 挂载数据卷
VOLUME ["/data"]

# 运行应用
CMD ["./main"]
