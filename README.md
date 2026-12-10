> 交接/续做先看 [docs/PROJECT.md](docs/PROJECT.md)（工程档案：电脑版 + 手机版）。

# 添乘填报助手（iOS 原生 App）

这是「数智重机助手」的**手机端程序版**（SwiftUI 原生 App，不是网页套壳）。

手机上只做界面和交互；真正的填写、提交、截图识别都由你电脑上的 Python 程序
（`E:\deepseek工作区\数智重机助手\gui.py` / `webapp.py`）在后台执行。
**只走局域网**：手机和电脑在同一个 Wi-Fi，公网隧道已移除。

## 功能

- **离线也能填**：没连电脑时先把记录「存到手机」，连上电脑后按保存顺序自动上传并填写
- 车上工作：工号、备注、开车/到达的日期时间与车站车次
- 客车添乘：车型车次、线路区间、起止时间、辆数吨数、机班、指导司机、
  两违两失/合理化建议、10 项鉴定评分
- 连接页/设置：程序地址（局域网）、访问密码、连接/断开、上传后是否自动提交
- 待上传列表：看还有几条没传、单条删除、一键清空、立即上传
- 运行状态与电脑屏幕截图（核对填得对不对）

## 代码结构

```
project.yml                 # XcodeGen 工程描述（iOS 16.0，target Tiancheng）
Sources/
  App.swift                 # @main
  Model.swift               # AppModel：登录/状态轮询/填写/提交/截图/队列上传
  Queue.swift               # 离线草稿快照 + 待上传队列（JSON 存沙盒）
  Theme.swift               # 颜色、卡片、输入行、按钮等基础组件
  RootView.swift            # 三页签主界面、离线提示条、连接页、截图页
  CarWorkView.swift         # 车上工作
  CoachView.swift           # 客车添乘（含 10 项鉴定）
  SettingsView.swift        # 设置 + 待上传管理
Resources/Assets.xcassets   # App 图标（tools/make_assets.py 生成）+ 主题色
tools/make_assets.py        # 用 Pillow 画图标
.github/workflows/build-ios.yml  # macOS runner 上编译出未签名 ipa
```

## 后端接口（电脑端 webapp.py 已支持）

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/login` | form `pin=xxxx`，成功返回 `sid` cookie |
| GET | `/api/state` | `{state,message,time,values,uptime}` |
| POST | `/api/fill` | JSON，work 或 cc 两种模式（字段见 `Queue.swift`） |
| POST | `/api/submit` | `{mode, action:"submit"\|"save"}` |
| POST | `/api/refresh_login` | 重启成铁通登录 |
| GET | `/api/screenshot` | 电脑当前屏幕 PNG |

## 编译与安装

1. 本目录推到 GitHub 后，Actions 自动在 `macos-15-intel` 上跑 `xcodegen generate` + `xcodebuild`，
   产物 `tiancheng-unsigned.ipa` 在 Artifacts 里下载。
2. Windows 上用 [Sideloadly](https://sideloadly.io/) 把这个 ipa 签进 iPhone：
   - 需要 iTunes 和一根数据线，填 Apple ID 自签
   - 免费签名有效期 **7 天**，到期用 Sideloadly 重签一次（App 数据保留）
   - 首次运行到「设置 → 通用 → VPN 与设备管理」信任证书

## 第一次使用

1. 电脑上双击 `启动.vbs`，切到「手机版」页签，记下显示的局域网地址（形如 `http://192.168.1.8:8765`）。
2. 手机连同一个 Wi-Fi，打开 App → 连接 → 填地址和访问密码（默认 `1234`）→ 连接。
3. 没网/没连电脑时也能填：点「存到手机」，回到电脑旁连上后自动上传并填写。
4. 要不要自动提交，在「设置 → 上传时 → 上传后自动提交」里选（默认只填不提交）。
