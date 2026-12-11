# Apex Live

原生 SwiftUI 的中文 F1 实时计时与排名应用，最低支持 iOS 16，无第三方运行依赖。

## 功能

- iOS 16.1+ 锁屏与灵动岛实时活动：显示前五名、差距、轮胎、中文姓名和更新时间；随 App 数据更新，iOS 后台可能暂停刷新。
- 中文化：当前车手、车队、赛道、赛会消息摘要、日期与无障碍朗读，支持中文搜索。
- 官方媒体：25 位车手照片和 11 支车队 2026 官方标志全部内置到 IPA，不使用截图裁切或第三方人物图；直播头部与分站详情赛道轮廓图保留本地替代图。
- Apple Sports 风格积分榜：圆形人物头像、国籍角标、完整车队图标、车队车手名单及独立胜场/积分列。
- 比赛周：切换菜单按三天大奖赛合并练习、排位与正赛，不再拆分入口；已结束比赛默认显示正式结果。
- 赛后结果：按年份＋赛道 ID＋大奖赛名称匹配；正赛名次、发车位置、完赛时间/退赛状态、积分、最快圈；排位 Q1/Q2/Q3；仅在包含冲刺赛时显示并加载冲刺结果，OpenF1 404 空数据不再报错。
- 历史赛会消息：按 meeting_key 获取整个比赛周，显示所属练习/排位/正赛，且与计时数据接口失败解耦；提供中文／中英对照／English 选择并记忆偏好，常用 FIA 句式离线翻译。
- TR 车队无线电：接入 OpenF1 公开录音索引，支持在线播放、历史索引离线缓存，以及用户主动触发的 iOS 英文语音识别转文字；无官方逐字稿，识别结果仅供辅助参考。
- 全新赛程页：按月份分组、固定双位数字日期、赛季进度、全部/未赛/已赛筛选，分站可展开赛道、分场时间与比赛结果。
- 直播计时塔：排名、排名升降、头车差距＋前车差距双行显示、上一圈、最近完成圈 S1／S2／S3、轮胎、估算胎龄与进站次数。
- 比赛期间可选每 5/10/20 秒刷新，非比赛期间每 5 分钟；支持下拉手动刷新。
- 增量获取差距和圈速，超时、限流及服务故障自动退避重试。
- 最近成功数据自动离线缓存；网络失败保留并明确标记旧数据。
- 关注车手、持久化星标、按姓名/缩写/车队/编号搜索与筛选。
- 场次切换、车手详情、赛会旗帜/处罚/安全车消息、赛道天气。
- 本赛季赛历（设备本地时间）、下一站动态倒计时、按时间排列的分场详情。
- 车手和车队积分榜；部分赛季接口故障时其余内容继续可用。
- 真实状态：非比赛时间明确显示“最近一场 / 已结束”，并区分数据时间和接收时间。

## 数据源

- OpenF1：https://openf1.org/ （实时计时）
- Jolpica：https://api.jolpi.ca/ （赛季赛程与积分）
- Formula 1 官方媒体：https://media.formula1.com/ （车手、车队与赛道图片）

本应用不是 Formula 1 官方产品，不包含未授权比赛视频。设置页提供 Formula 1 官方观看渠道入口。

## 云端构建

仓库根目录已包含 `.github/workflows/build-ipa.yml`。推送 main 或手动运行 Actions 后，会：

1. 用 XcodeGen 生成工程。
2. 在 iPhone 模拟器运行 XCTest。
3. 编译 Release iOS 原生可执行文件。
4. 检查主程序、Widget 扩展、Info.plist 与资源，打包并校验未签名 IPA。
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
