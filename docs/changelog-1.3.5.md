# 1.3.5 改动清单

- 版本号：`1.3.5 (9)`（`project.yml`：MARKETING_VERSION 1.3.4→1.3.5，CURRENT_PROJECT_VERSION 8→9）
- 本地提交：`636633c`（未推送、未打包）
- 改动文件：`Sources/Theme.swift`、`Sources/CarWorkView.swift`、`Sources/CoachView.swift`、`Resources/Assets.xcassets/AppIcon.appiconset/*`、`project.yml`
- 未改动：`Model.swift`、`Queue.swift`、`RecordsView.swift`、`RootView.swift`、`SettingsView.swift`、`PhotoStore.swift`、`App.swift`、`api/*`、电脑端任何文件

---

## 1. `Sources/Theme.swift`

| 位置 | 改动 | 说明 |
|---|---|---|
| `LimitedTextField.Coordinator.applyPlaceholder` | 由“写 attributedPlaceholder”改为 `tf.attributedPlaceholder = nil` | 全 App 的输入框一次性去掉浅色提示文字（车号/车次号/车站/区间/辆数/总重/计长/机班/时间都覆盖） |
| `TextAreaRow` | 删掉 `if text.isEmpty { Text(placeholder) … }` 覆盖层 | 存在不足 / 改进建议 / 值乘亮点 三个多行框也不再显示占位提示 |

未动：`Card`、`FieldV`、`FieldRow`、`SelectRow`、`SegmentRow`、`SegmentV`、`MiniMenu`、`DateField`、`ClockField`、`BigButton`、`StatusBanner`、`TrainRow`、`LineRow`、`DateClockV`、`LimitedTextField` 的“到上限不掐断”逻辑（拼音组字放行、超长只截新输入）。

> `TrainRow` / `LineRow` / `FieldRow` 仍在文件里，只是 1.3.5 不再被调用（保留以免影响别处）。

## 2. `Sources/CarWorkView.swift`（车上工作）

1. **新增「清空」**：标题 `车上工作` 右上角，13pt `Color.brand`；`clearDraft()` = `draft = WorkDraft()` + `kaicheItem = nil` + `daodaItem = nil` + `photoNote = ""`（只清当前表单和已选/已上传照片，**记录不动**）。
2. **开车 / 到达 两张卡重排**（原来是 `TrainRow` + 单独一行「车站」+ 带左侧文字标签的时间行）：
   ```
   HStack(alignment: .bottom, spacing: 6)
     车次种类   SegmentV   宽 58   （选项：无 / C / D / 0D / DJ）
     车次号     FieldV     宽 66   （键盘 numbersAndPunctuation，上限 6）
     车站       FieldV     自适应（上限 6）
   ```
   两排宽度相加 = 58 + 6 + 66 + 6 + 车站 = 满宽，左右与下面时间行齐平。
3. **时间行重写**（`timePhotoBlock` 签名去掉 `title` / `stage`）：
   ```
   时间（12pt 灰字，标签在上）
   HStack(spacing: 6)
     日期   DateField  frame(maxWidth: .infinity)
     时:分  ClockField frame(maxWidth: .infinity)   ← 与日期等宽
     相册   PhotosPicker 44×38，图标 SF Symbol "photo"，底色 brandSoft
   ```
   - **删除**：`◎ 拍照` 按钮、`showCamera` / `cameraStage` 状态、`.sheet(isPresented: $showCamera)`、文件末尾整个 `CameraPicker`（UIImagePickerController）结构体
   - **删除**：`时间敲 4 位数字，0212 → 02:12` 那行提示
   - **保留**：`○ 还没选照片 / ✓ 照片已上传 / 照片待上传` 状态行（11pt，照片已选时才有意义）
4. 其他保持：状态条、记录卡（前 3 条 + 共 N 条）、底部「存到手机 / 填到电脑 / 新建一条」、看页面、连上自动上传补传、点击空白收键盘。

## 3. `Sources/CoachView.swift`（电子添乘簿）

1. **第一排（新增四列一排）**，总宽 349，与第二排严格对齐：
   ```
   机车型号 SegmentV  99   （CoachDraft.models）
   车号     FieldV    92   （numberPad，上限 4）
   车次     SegmentV  48   （CoachDraft.checiTypes）
   车次号   FieldV    92   （numbersAndPunctuation，上限 5）
   间距 6×3 = 18  →  合计 349
   ```
   原来：机型+车号两列一排、车次单独一横排（TrainRow）。
2. **第二排**：
   ```
   线别     SegmentV  92   （lineOptions；默认空，不预填成渝线）
   区间起点 FieldV    自适应（上限 6）
   区间终点 FieldV    自适应（上限 6）
   间距 6×2 = 12 → 合计 349
   ```
   原来：`LineRow`（线别 + 起点 + 终点，左侧文字标签）。
3. **机班**：由 `FieldRow`（左标签 62pt 固定）改为 `FieldV`（标签在上、整行输入，上限 20 字）。
4. **辆数 / 总重 / 计长**：保持三列 `FieldV`，间距由 8 改 6；去掉占位文字。
5. **开始/结束 日期时间行**：`时:分` 去掉固定 84pt，改为与日期等分（`.frame(maxWidth: .infinity)`）。
6. **未改动**：右上「清空」（1.3.2 就有，逻辑仍是“保留机型/线别/机班”）、存在不足·改进建议·值乘亮点 三个预设块及其“+ 选一条加入”、评分 10 项扣星与「停车对标」自动补误差句、记录卡、底部三个按钮、`loadMemory()` 记忆逻辑。

## 4. 图标与版本

- `Resources/Assets.xcassets/AppIcon.appiconset/`：换成 P2（蓝底 + 圆形车头照片 + 左下白色「填」），40/58/60/80/87/120/180/1024 各尺寸已覆盖
- `project.yml`：版本 1.3.5 (9)

## 5. 怎么验证（装包后 3 分钟）

1. 车上工作：开车卡应是「车次种类 ▾ / 车次号 / 车站」一排；时间行「日期 / 时:分 / 相册」，没有相机图标
2. 两页右上都有「清空」；点它 → 表单清空、照片状态回到「还没选照片」，记录条数不变
3. 电子添乘：第一排四个控件右边缘与第二排「区间终点」右边缘对齐；车号、车次号输入框等宽
4. 任意输入框点进去，**框内没有灰字提示**；输满 4/5/6 位后继续打字不会删掉已输入的字符
5. 选相册照片 → 自动识别时间并填日期/时间；「填到电脑」仍会先传照片再填表

## 6. 回滚

```bash
cd E:\deepseek工作区\ios-app
git revert 636633c        # 或 git reset --hard 1.3.4 对应提交
```
---

## 7. 皮肤：方案 A「轻科技」（布局/尺寸未变）

| 组件 | 变化 |
|---|---|
| View.techInput(corner:height:)（新增，Theme.swift） | 输入框统一底纹：白→#F5F9FF 渐变底、冷色描边（#9CBBEA→#7FA6E4）、1.5pt 微落影，圆角 11、高 40 |
| FieldV / FieldRow / TrainRow / LineRow / MiniMenu / DateField | 全部改走 	echInput()（DateField 用 	echInput(height: height)） |
| ClockField（CarWorkView.swift） | 同样改走 	echInput()，去掉原来的灰底+细边 |
| Card | 圆角 14→15，白底上叠 80pt 高、8% 品牌蓝的顶部渐变微光；描边 #94B2E2 42%；阴影 12pt 柔和投影 |
| BigButton | 主按钮：三段蓝渐变 #4A86FF→#2F6BFF→#2258E8 + 顶部 35% 白高光 + rand 36% 的 12pt 投影；次按钮：#F3F8FF→#E5EFFF 玻璃渐变 + 冷色描边；幽灵按钮：#F1F5F9 + #E2E8F0 描边；字号 14→15、	racking 0.3、圆角 12→13 |
| SegmentRow（是否本指导组添乘） | 容器改成与输入框同款渐变底+描边，高 38→40，圆角 10→11；选中格仍是品牌蓝白字，**选中样式没动** |

**没动的**：所有控件的宽度/顺序/间距（车上工作 58/66/自适应、电子添乘 99/92/48/92 与 92/自适应/自适应）、字号层级（标签 12、输入 14~15）、状态条与记录卡的文字样式。
