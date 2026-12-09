# Apex Live

原生 SwiftUI 的中文 F1 实时计时与排名应用，最低支持 iOS 16，无第三方运行依赖。

## 功能

- 直播计时塔：排名、领跑者/前车差距、上一圈、轮胎、估算胎龄与进站次数。
- 比赛期间每 6 秒自动刷新，非比赛期间每 60 秒；支持下拉手动刷新。
- 增量获取差距和圈速，避免每次下载整场原始数据。
- 场次切换、车手详情、赛会旗帜/处罚/安全车消息、赛道天气。
- 本赛季赛历（设备本地时间）、下一站、每站练习/排位/正赛时间。
- 车手和车队积分榜。
- 真实状态：非比赛时间明确显示“最近一场 / 已结束”，网络失败保留旧数据。

## 数据源

- OpenF1：https://openf1.org/ （实时计时）
- Jolpica：https://api.jolpi.ca/ （赛季赛程与积分）

本应用不是 Formula 1 官方产品，不包含未授权比赛视频。设置页提供 Formula 1 官方观看渠道入口。

## 云端构建

仓库根目录已包含 `.github/workflows/build-ipa.yml`。推送 main 或手动运行 Actions 后，会：

1. 用 XcodeGen 生成工程。
2. 在 iPhone 模拟器运行 XCTest。
3. 编译 Release iOS 原生可执行文件。
4. 检查 Info.plist 与资源，打包并校验未签名 IPA。
5. 上传 `ApexLive-unsigned-ipa` artifact。

也可在 macOS 上执行：

```sh
brew install xcodegen
xcodegen generate
xcodebuild build -project ApexLive.xcodeproj -scheme ApexLive \
  -configuration Release -sdk iphoneos -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO
```

## 安装

交付的是**未签名 IPA**，iPhone 不能直接安装未签名包。使用 Sideloadly / AltStore 与自己的 Apple ID 签名安装；免费开发者证书通常每 7 天需要续签。不要使用来历不明的共享企业证书。
