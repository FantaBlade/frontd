# -------- build stage --------
FROM golang:alpine AS builder

WORKDIR /app

# 安装必要工具（仅构建期）
RUN apk add --no-cache git

# 先拷贝 go.mod / go.sum，利用 Docker cache
COPY go.mod go.sum ./
RUN go mod download

# 再拷贝源码
COPY . .

# buildx 会自动注入这两个参数
ARG TARGETOS
ARG TARGETARCH

# 构建可移植的静态二进制
RUN CGO_ENABLED=0 \
    GOOS=${TARGETOS:-linux} \
    GOARCH=${TARGETARCH:-amd64} \
    go build -trimpath -ldflags="-s -w" -o frontd .

# -------- runtime stage --------
FROM alpine:latest

# Alpine + musl 下，保证 /etc/hosts 优先生效
RUN printf "hosts: files dns\n" > /etc/nsswitch.conf

WORKDIR /app

# 只拷贝最终二进制
COPY --from=builder /app/frontd .

EXPOSE 4043

ENTRYPOINT ["/app/frontd"]
