# 构建阶段：使用 Go 1.25 Alpine 镜像
FROM golang:1.25-alpine AS builder

# 设置工作目录
WORKDIR /app

# 安装构建依赖
RUN apk add --no-cache git ca-certificates

# 复制 go.mod 和 go.sum（如果存在）
COPY go.mod ./

# 如果 go.sum 存在则复制（可选，因为 go mod download 会重新生成）
COPY go.sum* ./

# 下载依赖（如果 go.mod 存在）
RUN go mod download 2>/dev/null || true

# 复制源代码
COPY . .

# 构建应用 - 静态链接以确保在 Alpine 中运行
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o myapp .

# 最终阶段：使用 Alpine 3.20 作为基础镜像
FROM alpine:3.20

# 安装必要的运行时依赖
RUN apk --no-cache add ca-certificates

# 设置工作目录
WORKDIR /root/

# 从构建阶段复制二进制文件
COPY --from=builder /app/myapp .

# 设置可执行权限
RUN chmod +x ./myapp

# 暴露应用端口（根据实际应用修改）
EXPOSE 8081

# 定义启动命令
CMD ["./myapp"]
