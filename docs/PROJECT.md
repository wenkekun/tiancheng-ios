# 添乘填报助手 · 工程档案（电脑版 + 手机版）

> 这份文档是「换电脑 / 新开会话 / 换人接手」时的唯一入口。开车前先看这里，别再从聊天记录里考古。
> 最后更新：2026-12-10

---

## 1. 这是什么

铁路添乘填报的**自动化工具**，两套：

| 端 | 位置 | 作用 |
|---|---|---|
| 电脑版「数智重机助手」 | `E:\deepseek工作区\数智重机助手\` | 桌面程序（Tkinter），把「车上工作」「电子添乘簿」两套表单自动填进内网系统「数智重机」（经成铁通入口打开 Edge 操作） |
| 手机版「添乘填报助手」 | `E:\deepseek工作区\ios-app\` | SwiftUI 原生 iOS App，**只通过 WiFi 连本电脑**；不能连时先存手机，连上后自动顺序上传并由电脑填表 |

内网、无外网、个人 Apple ID 自签 7 天。

---

## 2. 电脑版（数智重机助手）

### 2.1 文件

| 文件 | 作用 |
|---|---|
| `gui.py` | 主窗口、两套表格的 UI、预设设置窗口、调 webapp 服务、启动浏览器自动化 |
| `webapp.py` | 内置 HTTP 服务（默认 8765），给手机端提供 `/api/*`；也是「填表」编排层 |
| `autofill.py` | 车上工作表自动化（CDP 操作 Edge） |
| `autofill_chengche.py` | 电子添乘簿自动化 |
| `bg.py` | 找/启 Edge 调试实例、连接 CDP、截图 |
| `edge_launcher.py` | 启动 Edge（无头/隐藏）、cookie 共用（Junction 指向真实用户资料目录） |
| `chengtie_link.py` | 走成铁通入口打开数智重机（避免登录过期） |
| `crew_table.py` | 读配班表 `.xls`，姓名 → 工号 |
| `ocr_time.py` | 照片时间识别（水印） |
| `photo_trip.py` | 照片归档到「照片文件夹/出发车次+到达车次/站名.jpg」 |
| `presets_store.py` | 预设（存在不足/改进建议/值乘亮点/线别）读写 `预设设置.json` |
| `preset_text.py` | 内置默认预设文本 |
| `login_once.py` / `登录数智重机.bat` | 一次性登录辅助（现在一般不需要） |
| `启动.vbs` | 正常启动器（无窗口） |
| `config.json` / `web_cfg.json` / `chengche_cfg.json` | 端口、pin、照片文件夹、配班表路径等 |

### 2.2 两台机器上都要准备的东西

- Edge（已登录数智重机/成铁通）
- 配班表：`chengche_cfg.json` 里 `"crew_table"` 指向 `.xls` 路径，换电脑要改
- 照片文件夹：`chengche_cfg.json` 里照片目录，按「车次车次/站名.jpg」组织
- 预设：`预设设置.json`（存在不足、改进建议、值乘亮点、线别 8 条）

### 2.3 手机端调用的接口（webapp.py）

| 接口 | 说明 |
|---|---|
| `POST /api/login` | `{pin}` → `{sid}`；之后请求带 `sid` |
| `GET /api/health` | 版本号、已连接、待上传数、lanIP |
| `GET /api/state` | 电脑端当前配置/预设/待上传数量 |
| `GET /api/presets` | 预设文字、线别、机型、车次种类（**需带已登录 sid**） |
| `POST /api/fill` | 车上工作 `type=work`、电子添乘 `type=cc`，同步返回 `{ok,job}` |
| `GET /api/job/{id}` | 轮询填表结果 |
| `POST /api/photo` | 照片上传 `{data(base64),stage,station,train,...}` → 归档 + 识别时间 |
| `POST /api/judge` | 查询最近一次提交结果（手机端「查看」） |

字段契约见 `webapp.py` 顶部注释与 `ios-app/Sources/Model.swift` 的 `FillBody`。

---

## 3. 手机版（ios-app）

### 3.1 结构

```
Sources/
  App.swift            入口，环境对象注入
  Model.swift          网络、鉴权、队列、填表/照片、预设；FillBody 字段名即接口契约
  Queue.swift          离线队列（jobs.json，最多 200 条，带 state/照片）
  Theme.swift          设计系统：颜色、Card、FieldRow/FieldV、MiniMenu、SegmentRow、BigButton、StatusBanner、techInput 皮肤
  RootView.swift       三页 Tab + 状态横幅 + 「连接」弹窗（发现/手输地址/pin）
  CarWorkView.swift    车上工作（车次种类+车次号+车站 → 日期/时:分/相册 → 记录）
  CoachView.swift      电子添乘簿（机型/车号/车次/车次号、线别+起终点、起止时间、辆数总重计长、机班、指导组添乘、预设、评分）
  RecordsView.swift    记录详情（含照片、删除）
  SettingsView.swift   地址、pin、版本、清空队列
  PhotoStore.swift     照片落盘（Library/Photos）
```

- 工程由 **XcodeGen** 生成：`project.yml` → `xcodegen generate` → `build-ios.yml` 里 `xcodebuild` 打 **未签名 ipa**
- 仓库：`https://github.com/wenkekun/tiancheng-ios`（公开；私有仓库的 macOS runner 会被取消）
- CI：GitHub Actions `.github/workflows/build-ios.yml`（`macos-15-intel`，**macos-13 已退役**），产物 `tiancheng-unsigned-ipa`
- 备用 CI：Codemagic（`codemagic.yaml`，免费机排队较久）

### 3.2 版本线（都已发布过 ipa）

| 版本 | 内容 |
|---|---|
| 1.0.0 | 首个原生包：仪表盘 + 图文速填 |
| 1.1.0 | WiFi 模式 + 离线队列 + 自动上传 |
| 1.2.0 | 车上工作精简为 车次/车号/司机/编组（后被 1.3.x 推翻） |
| 1.3.3 | 「车上工作 / 电子添乘」两页 tab、记录页、预设、评分 |
| 1.3.4 | 输入法超限不掐断（整段提交 + 超限整段回退） |
| 1.3.5 | 版式对齐设计稿（一排三格、日期时间等分、仅相册）、去占位、轻科技皮肤 |
| 1.3.6 | 电子添乘第一排与第二排对齐；连上自动拉预设 |
| 1.3.7 | 修 `resources` 无效导致的「图标/资源不进包」 |

### 3.3 打包流程（本机）

```powershell
cd E:\deepseek工作区\ios-app
& 'E:\tools\PortableGit\bin\git.exe' push origin main        # 常被 reset，循环重试
# 等 Actions run（按 head_sha 匹配！）
# 下载 artifact zip → 解出 tiancheng-unsigned.ipa
Copy-Item <ipa> 'E:\deepseek工作区\添乘填报助手-<ver>.ipa'
```

安装：Sideloadly → 拖 ipa → Apple ID → Start（7 天自签，到期重装）。

---

## 4. 业务规则（用户明确过、不要再猜）

### 车上工作（不是「客车添乘」）
- 字段：**车次种类（下拉：无/C/D/0C/DJ）+ 车次号 + 车站 + 日期 + 时间**，开车、到达各一组
- 不要车号、不要编组、不要车组、不要司机
- 日期默认今天；时间可输 4 位数字自动转 `02:12`
- 照片：开车、到达各一张，**只能从相册选**（不要相机），识别时间；照片要上传到电脑
- 上车照片命名：`开车站+开车车次+时间`、`到达站+到达车次+时间`

### 电子添乘簿（= 客车添乘）
- 机车型号：FXD3J / FXD1J / KZ25TA（下拉）；车号 4 位数字
- 车次：种类（无/C/D/0C/DJ）+ 编号 1~5 位数字
- 线别：预设 8 条（兰渝、东环、襄渝、巴南、渝怀、沪蓉、高南、重庆枢纽），**默认空**
- 区间：起点/终点各 ≤6 字
- 机班：输姓名（两人逗号隔开），电脑端按配班表 **姓名→工号** 匹配
- 是否本指导组添乘：分段选择（不是下拉）
- 存在不足 / 改进建议 / 值乘亮点：手机上只给「选一条加入」，可多条，用「；」隔开
- 评分：10 项默认 10 星，勾选「有不足」的项扣 1 星；勾「停车对标」时自动补「营业站对标不准，误差 0.5~1.8 米」（0.5~1.8 随机，保留 1 位小数）
- 照片：**电子添乘不要照片**

### 通用
- 两页都有「清空」（清当前页已填 + 已选/已上传照片，记录不动）
- 记录最多 200 条，存在手机里，杀后台也不丢；断网先存，连上自动补传补填
- 输入框**不要任何浅色占位提示**；到上限**不掐断**已输入内容
- 记录列表放页面最下方

---

## 5. 已踩过的坑（别再踩）

1. **XcodeGen 没有 `resources:` 键** → 用 `sources: - path: Resources` + `buildPhase: resources`，否则 Assets/图标静默丢失
2. `info.properties` 里写死 `CFBundleShortVersionString` 会覆盖 `MARKETING_VERSION` → 用 `$(MARKETING_VERSION)`
3. iOS 图标有缓存：同一版本号重装可能还是旧图标；换图标要 bump build
4. `macos-13` runner 已退役，排队到超时被取消 → 用 `macos-15-intel`
5. 私有仓库的 macOS runner 会被取消 → 仓库必须公开
6. 输入法（中文）走 marked text，`shouldChangeCharactersIn` 里直接拒绝会吞字 → 放行、`editingChanged` 里超限整段回退
7. 电脑端进程必须由用户从资源管理器启动；沙箱起进程会把临时目录/凭据带歪（Edge 配置、Junction 会被聚到沙箱临时目录）
8. `webapp` 预设接口要 sid；手机端连上后要主动 `fetchPresets`
9. Edge 用户资料目录被占用时无法启动；`bg.py` 用 Junction「共用」真实资料目录，不要在沙箱里跑
10. `git push` 到 GitHub 在本机常被 reset，需要循环重试；CI 监控要按 `head_sha` 匹配，否则看的是旧 run

---

## 6. 交接 / 新会话怎么接着干

1. 读本文件 → 需要细节再读 `docs/legacy-pc-chat.md`（电脑版当初的需求演进）
2. 电脑版改动：改完 `python -m py_compile`，`Stop-Process pythonw` 后用 `启动.vbs` 重启，让用户点一次「刷新登录」
3. 手机版改动：本地改 → 推送 → 等 Actions → 下载 ipa → 命名 `添乘填报助手-<版本>.ipa` 交付
4. **打包/推送前先给用户看改动清单或截图，得到明确同意再打**（用户明确要求过）
