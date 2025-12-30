# GitLab Runner 关键配置要点详解

本文档详细介绍了在使用 Docker executor 配置 GitLab Runner 过程中的关键配置点，特别是 Docker 套接字挂载和 Runner 注册过程。

## Docker 套接字挂载

### 关键配置

在 [docker-compose.yml](file:///E:/prj/simple-gitlab-cicd/docker-compose.yml) 文件中，关键的配置是 Docker 套接字的挂载：

```yaml
volumes:
  - ./volumes/runner_config:/etc/gitlab-runner
  - //var/run/docker.sock:/var/run/docker.sock  # Windows宿主机共享套接字
```

### 技术原理

1. **Docker 套接字 (docker.sock)**：
   - 位于 `/var/run/docker.sock`，是 Docker 守护进程与客户端通信的 Unix 套接字
   - 通过挂载此文件，容器内的进程可以直接与宿主机的 Docker 守护进程通信

2. **Windows 环境特殊性**：
   - 路径使用 `//var/run/docker.sock` 格式以兼容 Windows Docker Desktop
   - 允许容器中的 GitLab Runner 执行 Docker 命令操作宿主机 Docker 服务

3. **安全考虑**：
   - 挂载 Docker 套接字等同于给予容器 root 级别权限
   - 在生产环境中应考虑更安全的替代方案

### 实际应用

在 CI/CD 流程中，通过套接字挂载实现的功能：
- 构建 Docker 镜像 (`docker build`)
- 推送镜像到仓库 (`docker push`)
- 运行容器 (`docker run`)
- 管理容器生命周期

## GitLab Runner 配置过程

### 1. 注册前准备

#### 获取注册令牌
- 登录 GitLab 管理界面
- 进入 Admin Area > Runners
- 或在项目/组设置中找到 CI/CD > Runners
- 复制 Registration Token

#### 确定配置参数
- **URL**: GitLab 实例地址 (`http://192.168.31.61:8939`)
- **Token**: 从 GitLab 获取的注册令牌 (`2j5ByDhn7syYbTzhL9yF`)
- **Executor**: 选择执行器类型 (`docker`)
- **Docker Image**: 默认执行镜像 (`docker:29.1.3-cli`)

### 2. 注册脚本解析

#### [docker-runner_register.bat](file:///E:/prj/simple-gitlab-cicd/docker-runner_register.bat) 脚本参数详解

```batch
docker exec -it simple-gitlab-cicd-gitlab-runner-1 gitlab-runner register ^
  --non-interactive ^                        # 非交互式注册（适合脚本）
  --url "http://192.168.31.61:8939" ^       # GitLab 服务器地址
  --registration-token "2j5ByDhn7syYbTzhL9yF" ^ # 注册令牌
  --executor "docker" ^                      # 使用 Docker 执行器
  --docker-image "docker:29.1.3-cli" ^      # CI/CD 任务使用的 Docker 镜像
  --description "docker-runner" ^            # Runner 描述
  --tag-list "test,prod,dev" ^              # 标签，用于任务调度
  --docker-volumes "/var/run/docker.sock:/var/run/docker.sock" ^ # 挂载 Docker 套接字
  --docker-pull-policy "if-not-present"     # Docker 镜像拉取策略
```

### 3. Docker 执行器特殊配置

#### 关键参数说明

- `--executor "docker"`:
  - 指定使用 Docker 容器执行 CI/CD 任务
  - 每个 Job 都在独立的 Docker 容器中运行

- `--docker-image "docker:29.1.3-cli"`:
  - CI/CD 任务的默认运行环境
  - 包含 Docker CLI 工具，可以执行 Docker 命令

- `--docker-volumes`:
  - 挂载卷确保容器内可以访问宿主机 Docker 服务
  - 必须包含 Docker 套接字挂载

- `--docker-pull-policy`:
  - `"if-not-present"`: 本地不存在时才从远程拉取
  - 可选值: `"always"`, `"never"`, `"if-not-present"`

### 4. 标签系统配置

#### 标签作用
- `--tag-list "test,prod,dev"` 配置 Runner 标签
- 在 [.gitlab-ci.yml](file:///E:/prj/simple-gitlab-cicd/go-project/.gitlab-ci.yml) 中使用 `tags` 指定匹配的 Runner

#### 标签匹配示例
```yaml
build-job:
  stage: build
  tags:
    - test  # 只在带有 test 标签的 Runner 上运行
  script:
    - docker build -t myapp .
```

## 配置验证

### 1. 检查 Runner 状态

```bash
# 查看注册的 Runner
docker exec -it simple-gitlab-cicd-gitlab-runner-1 gitlab-runner list

# 查看 Runner 配置
docker exec -it simple-gitlab-cicd-gitlab-runner-1 cat /etc/gitlab-runner/config.toml
```

### 2. 验证 Docker 访问

在 CI/CD 脚本中添加验证命令：
```yaml
test-docker-access:
  script:
    - docker version      # 检查 Docker 客户端版本
    - docker info         # 检查 Docker 服务状态
    - docker ps           # 验证可以访问 Docker 服务
```

## 常见问题与解决方案

### 1. Docker 套接字权限问题

**问题**: `permission denied` 访问 docker.sock
**解决方案**: 
- 确保 Docker 服务正常运行
- 在 Linux 环境中，可能需要添加用户到 docker 组

### 2. 网络连通性问题

**问题**: Runner 无法连接到 GitLab
**解决方案**:
- 确认 URL 配置正确
- 检查网络策略和防火墙设置
- 验证 GitLab 服务状态

### 3. 镜像拉取失败

**问题**: Docker executor 无法拉取指定镜像
**解决方案**:
- 检查镜像名称和版本
- 确认网络连接和镜像仓库访问权限
- 验证 Docker Hub 或私有仓库访问配置

## 最佳实践

### 1. 安全配置
- 使用专用的 GitLab Runner 用户
- 限制挂载的卷和访问权限
- 定期更新注册令牌

### 2. 性能优化
- 合理设置资源限制
- 使用适当的 Docker 镜像拉取策略
- 配置缓存卷以提高构建速度

### 3. 监控与维护
- 定期检查 Runner 日志
- 监控资源使用情况
- 及时更新 GitLab 和 Runner 版本

## 生产环境部署注意事项

1. **安全性**:
   - 不要在生产环境中挂载根目录或敏感文件
   - 使用专用网络隔离 CI/CD 环境
   - 定期轮换注册令牌

2. **高可用性**:
   - 部署多个 Runner 以提高可用性
   - 配置负载均衡
   - 实施监控和告警

3. **性能**:
   - 根据负载调整资源分配
   - 使用缓存机制加速构建
   - 配置适当的清理策略