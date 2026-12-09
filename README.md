# 添乘填报助手 · iOS 版

把电脑上「数智重机填报助手」的**手机版网页**包成一个 iPhone App：桌面有图标、全屏打开、记住登录。

```
iPhone App（WKWebView 壳）
   └─ 打开 → https://zhongjilx.loca.lt   （= 你电脑上的「手机版」页面）
         或 同 Wi-Fi 下 http://电脑IP:8765   （更快）
```

App 本身不含业务逻辑：**电脑上的程序必须开着**，App 只是它的手机入口。

## 一、文件说明

| 文件 | 作用 |
| --- | --- |
| `www/index.html` | App 打开后的连接页：填程序地址 → 全屏进入网页，地址记在本机 |
| `capacitor.config.json` | 应用名「添乘填报助手」、包名 `com.zhongji.tiancheng` |
| `resources/icon.png`、`splash.png` | 图标和启动图（蓝底白字「填」，可用 `make_icons.py` 重新生成） |
| `.github/workflows/build-ios.yml` | GitHub 云端 macOS 编译，产出未签名 `.ipa` |
| `package.json` | Capacitor 6 依赖 |

## 二、打包（在 Windows 上就能做）

1. **推到 GitHub**（Private 仓库也可以，Actions 有免费额度）：

```powershell
cd E:\deepseek工作区\ios-app
git init
git add .
git commit -m "init"
git remote add origin https://github.com/你的用户名/tiancheng-ios.git
git push -u origin main
```

2. 打开仓库 → **Actions** → `Build unsigned iOS IPA` → `Run workflow`（或等 push 自动跑），约 5–10 分钟。
3. 运行结束后页面底部 **Artifacts** → 下载 `tiancheng-unsigned-ipa`，解压得到 `tiancheng-unsigned.ipa`。

## 三、签名安装

1. Windows 装 [Sideloadly](https://sideloadly.io/) 和**苹果官网版 iTunes**（不要 Microsoft Store 版）。
2. iPhone 数据线连电脑，手机上点「信任此电脑」。
3. Sideloadly：IPA 选 `tiancheng-unsigned.ipa`，Apple ID 填自己的，Start，输入密码 + 双重认证验证码。
4. iPhone：设置 → 通用 → VPN与设备管理 → 信任该开发者。
5. 桌面出现「添乘填报助手」，打开。

## 四、第一次打开

1. 打开 App，首页是「程序地址」输入框，默认 `https://zhongjilx.loca.lt`——以**电脑程序「手机版」页签显示的地址**为准，不一致就改掉。
2. 点「打开」→ 进入网页 → 输入访问密码（默认 **1234**）。
3. 之后每次打开 App 会自动跳到这个地址；想换地址：打开 App 后 1.2 秒内点一下屏幕，回到输入框改。

> 同 Wi-Fi 时用局域网地址（`http://电脑IP:8765`）秒开；出门用流量时用公网地址。两个地址都能在电脑程序里看到。

## 五、7 天续签（必须）

免费 Apple ID 签的 App **7 天失效**。二选一：

- **AltStore 自动续签（推荐）**：Windows 装 [AltServer](https://altstore.io/) + iTunes + iCloud（官网版），手机同一 Wi-Fi，AltStore 登录同一 Apple ID，之后自动后台续签。
- **手动重签**：每 7 天用 Sideloadly 重装一次，数据保留。

免费账号限制：同时最多 3 个自签 App，证书偶尔被吊销，重签即可。

## 六、常见问题

- **打开后白屏/连不上**：电脑程序没开，或隧道断了。电脑上「手机版」页签显示「电脑端离线」时 App 也连不上。
- **提示「Tunnel website ahead!」**：local-tunnel 的验证页，密码填电脑程序手机版页上显示的本机公网 IP，通过一次后手机记住。
- **登录过期**：在网页里点「刷新登录」，或回电脑点「填入页面」按提示刷新。
- **想换应用名/包名**：改 `capacitor.config.json` 的 `appName` / `appId`，重新打包。包名一旦装上别再改，否则算新 App、要重新签名。
- **想在 App Store 上架或免 7 天**：买 Apple Developer Program（$99/年），用 TestFlight（90 天）或 Ad Hoc 分发。
