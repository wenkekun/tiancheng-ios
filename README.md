# 添乘填报助手（iOS 原生 App）

这是「数智重机助手」的**手机端程序版**（SwiftUI 原生 App，不是网页套壳）。

手机上只做界面和交互；真正的填写、提交、截图识别都由你电脑上的 Python 程序
（`E:\deepseek工作区\数智重机助手\webapp.py`）在后台执行。所以电脑要开着、程序在跑，
手机通过公网地址（或同一 Wi-Fi 下的局域网地址）连到它。

## 功能

- 首页：连接状态、运行状态、电脑屏幕截图（跑批时看进度）、一键搜索车次
- 客车添乘：模式/车型/车次、线路区间、起止时间、辆数吨数、机班、指导司机、
  两违两失/合理化建议、10 项鉴定评分，保存 / 提交 / 截图
- 货车添乘：日期时间、站名车次、备注，保存 / 提交
- 设置：程序地址、访问密码、重连/断开、刷新登录

## 代码结构

```
project.yml                 # XcodeGen 工程描述（iOS 16.0，target Tiancheng）
Sources/
  App.swift                 # @main
  Model.swift               # AppModel：登录/状态轮询/保存/提交/截图/刷新登录
  Theme.swift               # 颜色、卡片、输入行、按钮等基础组件
  RootView.swift            # 连接页、三页签主界面、截图页
  CarWorkView.swift         # 货车添乘
  CoachView.swift           # 客车添乘（含 10 项鉴定）
  SettingsView.swift        # 设置
  Info.plist                # 由 project.yml 生成
Resources/Assets.xcassets   # App 图标（tools/make_assets.py 生成）+ 主题色
tools/make_assets.py        # 用 Pillow 画图标
.github/workflows/build-ios.yml  # macOS runner 上编译出未签名 ipa
```

## 后端接口（电脑端 webapp.py 已支持）

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/login` | form `pin=xxxx`，成功返回 `sid` cookie |
| GET | `/api/state` | `{state,message,time,values,uptime}` |
| POST | `/api/fill` | JSON，work 或 cc 两种模式（字段见 `Model.swift`） |
| POST | `/api/submit` | `{mode, action:"submit"\|"save"}` |
| POST | `/api/refresh_login` | 重启成铁通登录 |
| GET | `/api/screenshot` | 电脑当前屏幕 PNG |

## 编译与安装

1. 把本目录推到 GitHub（仓库里已带 Actions 工作流）。
2. Actions 在 macOS 上跑 `xcodegen generate` + `xcodebuild`，产物 `tiancheng-unsigned.ipa`
   在 Artifacts 里下载。
3. Windows 上用 [Sideloadly](https://sideloadly.io/) 把这个 ipa 签进 iPhone：
   - 需要一台能装 iTunes 的 Windows 和一根数据线
   - 免费 Apple ID 签名有效期 **7 天**，到期用 Sideloadly 重签一次即可（App 数据保留）
   - 或在 iOS 设置里信任你的开发者证书

## 第一次使用

1. 电脑上启动 `webapp.py`（保持运行），确认它显示的公网地址。
2. 手机打开 App，填这个地址（默认 `https://zhongjilx.loca.lt`），输入访问密码（默认 `1234`）。
3. 同 Wi-Fi 时也可以填局域网地址，例如 `http://192.168.1.8:8765`，更快更稳。
