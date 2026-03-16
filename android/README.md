# 中书省 Android 应用

三省六部制移动端应用 - Android 客户端

## 技术栈

- **语言**: Kotlin
- **UI 框架**: Jetpack Compose
- **架构**: MVVM
- **导航**: Navigation Compose
- **依赖注入**: (待添加)
- **网络**: (待添加)

## 项目结构

```
app/
├── src/main/
│   ├── java/com/zhongshu/app/
│   │   ├── MainActivity.kt          # 主活动入口
│   │   └── ui/theme/
│   │       └── Theme.kt             # 主题定义
│   ├── res/
│   │   ├── values/
│   │   │   ├── colors.xml           # 颜色资源
│   │   │   ├── strings.xml          # 字符串资源
│   │   │   └── themes.xml           # 主题样式
│   │   └── xml/
│   │       ├── backup_rules.xml     # 备份规则
│   │       └── data_extraction_rules.xml  # 数据提取规则
│   └── AndroidManifest.xml          # 应用清单
├── build.gradle.kts                 # 模块构建配置
└── proguard-rules.pro               # 混淆规则 (待创建)
```

## 构建要求

- Android Studio Hedgehog (2023.1.1) 或更高版本
- JDK 17
- Android SDK 34
- Gradle 8.2+

## 构建命令

```bash
# 调试构建
./gradlew assembleDebug

# 发布构建
./gradlew assembleRelease

# 运行测试
./gradlew test
```

## 功能模块 (规划)

- [x] 项目脚手架
- [x] 主活动 (MainActivity)
- [x] 底部导航栏
- [x] 主题系统
- [ ] 首页 (待办事项)
- [ ] 任务管理
- [ ] 文书管理
- [ ] 个人中心
- [ ] API 集成
- [ ] 本地存储

## 版本历史

- v1.0.0 (2026-03-15): 初始版本，项目脚手架完成

## 开发者

中书省 · 三省六部制项目组
