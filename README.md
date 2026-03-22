# Emby Theater

> 一款跨平台第三方 Emby 媒体播放器，支持 Android、iOS、Windows、macOS 和 Linux。

![Flutter](https://img.shields.io/badge/Flutter-3.x-blue) ![License](https://img.shields.io/badge/license-MIT-green)

---

## 功能特性

| 功能 | 说明 |
|------|------|
| **多服务器管理** | 添加、切换多个 Emby 服务器，安全存储登录凭据 |
| **媒体库浏览** | 响应式网格布局，支持电影/剧集/音乐，分页加载 |
| **继续观看** | 自动记录进度，断点续播 |
| **高清播放器** | 基于 libmpv，支持硬件解码、字幕、多音轨、倍速 |
| **全局搜索** | 跨媒体库实时搜索 |
| **离线下载** | 下载到本地，支持离线播放 |
| **深色影院主题** | 蓝紫主色调，专业影视体验 |

---

## 技术栈

- **框架**: Flutter 3.x (Dart)
- **状态管理**: Riverpod 2.x
- **路由**: GoRouter
- **播放器**: media_kit (libmpv)
- **本地存储**: Hive + FlutterSecureStorage
- **网络**: Dio

---

## 快速开始

### 环境要求

- Flutter SDK ≥ 3.16.0
- Dart SDK ≥ 3.2.0
- Android Studio / Xcode（移动端）
- Visual Studio 2022（Windows）

### 安装运行

```bash
# 1. 进入项目目录
cd emby_theater

# 2. 安装依赖
flutter pub get

# 3. 运行（选择目标平台）
flutter run -d android     # Android
flutter run -d ios         # iOS
flutter run -d windows     # Windows
flutter run -d macos       # macOS
flutter run -d linux       # Linux
```

---

## 项目结构

```
lib/
├── core/
│   ├── constants/      # 颜色、API 路径常量
│   ├── network/        # Dio 客户端
│   ├── router/         # GoRouter 路由
│   ├── storage/        # Hive 初始化
│   └── utils/          # 响应式工具
├── data/
│   ├── models/         # 数据模型
│   ├── datasources/    # API 服务
│   └── repositories/   # 数据仓库
├── presentation/
│   ├── providers/      # Riverpod 状态
│   ├── screens/        # 各功能页面
│   ├── widgets/        # 公共组件
│   └── themes/         # 深色影院主题
└── services/           # 下载服务
```

---

## 使用说明

1. 启动 APP，输入 Emby 服务器地址（如 `http://192.168.1.100:8096`）
2. 点击「连接服务器」验证连通性
3. 输入用户名和密码登录
4. 享受您的媒体库！

---

## 许可证

MIT License
