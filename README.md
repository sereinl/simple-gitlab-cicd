# GitLab CI/CD 本地演示环境

本项目演示了如何使用 Docker 配置 GitLab CI/CD 环境，包括 GitLab 服务器、GitLab Runner、Docker Registry 的完整配置和使用流程。

## 项目架构

- **GitLab CE**: GitLab 服务器，提供代码仓库和 CI/CD 管理界面
- **GitLab Runner**: CI/CD 执行器，使用 Docker executor 执行构建任务
- **Docker Registry**: 本地 Docker 镜像仓库，用于存储构建的镜像
- **Go 应用**: 示例项目，演示 CI/CD 流程

## 系统要求

- Docker
- Docker Compose
- Windows 环境（支持 Docker 套接字共享）

## 快速开始

### 1. 启动 GitLab 服务

```bash
docker-compose up -d
```

这将启动以下服务：
- GitLab CE (http://192.168.31.61:8939)
- GitLab Runner
- Docker Registry (http://192.168.31.61:8940)

### 2. 注册 GitLab Runner

等待 GitLab 容器启动完成后（大约需要 3-5 分钟），运行注册脚本：

```bash
docker-runner_register.bat
```

或者手动执行注册命令：

```bash
docker exec -it simple-gitlab-cicd-gitlab-runner-1 gitlab-runner register \
  --non-interactive \
  --url "http://192.168.31.61:8939" \
  --registration-token "2j5ByDhn7syYbTzhL9yF" \
  --executor "docker" \
  --docker-image "docker:29.1.3-cli" \
  --description "docker-runner" \
  --tag-list "test,prod,dev" \
  --docker-volumes "/var/run/docker.sock:/var/run/docker.sock" \
  --docker-pull-policy "if-not-present"
```

### 3. 访问 GitLab

打开浏览器访问 http://192.168.31.61:8939

默认管理员账户：
- 用户名: root
- 密码: 在首次启动时会生成，可以在 GitLab 容器日志中查看

### 4. 创建项目并配置 CI/CD

1. 在 GitLab 中创建新项目
2. 将 [go-project](file:///E:/prj/simple-gitlab-cicd/go-project) 目录下的内容推送至项目
3. 项目中已包含 [.gitlab-ci.yml](file:///E:/prj/simple-gitlab-cicd/go-project/.gitlab-ci.yml) 文件，会自动触发 CI/CD 流程

## 项目配置详解

### docker-compose.yml

该文件定义了三个主要服务：

#### GitLab CE 服务
- 使用 `gitlab/gitlab-ce:latest` 镜像
- 配置外部访问地址为 `http://192.168.31.61:8939`
- 端口映射: 主机 8939 → 容器 8939
- 数据持久化到本地 `./volumes/` 目录

#### GitLab Runner 服务
- 使用 `gitlab/gitlab-runner:latest` 镜像
- 挂载 Docker 套接字以在容器中执行 Docker 命令
- 配置为依赖 GitLab CE 服务

#### Docker Registry 服务
- 使用 `registry:3.0` 镜像
- 端口映射: 主机 8940 → 容器 5000
- 允许删除镜像
- 数据持久化到本地 `./volumes/registry_data` 目录

### docker-runner_register.bat

此批处理脚本用于在 Windows 环境中注册 GitLab Runner：

- URL: http://192.168.31.61:8939 (GitLab 服务器地址)
- Registration Token: 2j5ByDhn7syYbTzhL9yF (在 GitLab 管理界面可获取)
- Executor: Docker (使用 Docker 执行器)
- Docker Image: docker:29.1.3-cli (用于执行 CI/CD 任务的镜像)
- Tags: test,prod,dev (用于任务调度的标签)
- Volumes: 挂载 Docker 套接字以在容器中执行 Docker 命令

### go-project/.gitlab-ci.yml

CI/CD 配置文件定义了构建流程：

```yaml
stages:
  - test

build-push:
  stage: test
  tags:
    - test
  script:
    - echo "Hello GitLab Runner!"
    - echo "代码根目录：$CI_PROJECT_DIR"
    - ls -l $CI_PROJECT_DIR
    - docker build -t myapp:1.0 .
    - docker tag myapp:1.0 localhost:8940/myapp:1.0
    - docker push localhost:8940/myapp:1.0
    - docker rm -f myapp-container || true
    - docker run -d -p 8081:8081 --name myapp-container localhost:8940/myapp:1.0
```

## CI/CD 工作流程

1. **触发**: 推送代码到 GitLab 触发 CI/CD 流程
2. **调度**: GitLab 根据标签（test）选择合适的 Runner
3. **执行**: Runner 使用 Docker executor 运行构建脚本
4. **构建**: 构建 Go 应用并创建 Docker 镜像
5. **推送**: 将构建的镜像推送到本地 Docker Registry
6. **部署**: 运行构建的镜像作为容器服务

## Go 项目说明

[go-project](file:///E:/prj/simple-gitlab-cicd/go-project) 目录包含一个简单的 Go Web 应用：

- [main.go](file:///E:/prj/simple-gitlab-cicd/go-project/main.go): 简单的 HTTP 服务器，监听 8081 端口
- [Dockerfile](file:///E:/prj/simple-gitlab-cicd/go-project/Dockerfile): 多阶段构建 Docker 镜像
- [go.mod](file:///E:/prj/simple-gitlab-cicd/go-project/go.mod): Go 模块定义
- [.gitlab-ci.yml](file:///E:/prj/simple-gitlab-cicd/go-project/.gitlab-ci.yml): CI/CD 配置

## 故障排除

### GitLab 启动缓慢
- GitLab CE 首次启动可能需要 3-5 分钟
- 检查容器日志: `docker-compose logs gitlab-ce`

### Runner 注册失败
- 确认 GitLab 服务已完全启动
- 检查网络连接: `docker exec -it simple-gitlab-cicd-gitlab-runner-1 ping gitlab-ce`

### Docker 套接字权限问题
- 确保 Docker 服务正在运行
- 检查套接字挂载路径是否正确

## 安全说明

- 生产环境中应使用更安全的密码和访问控制
- 注册令牌应定期更换
- 考虑使用 HTTPS 加密通信

## 清理环境

停止并删除所有容器和相关数据：

```bash
docker-compose down -v
```

注意：`-v` 参数会删除所有挂载的卷，包括 GitLab 数据和 Registry 数据。