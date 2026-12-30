# macos-widgets

自用的 macOS 小工具，全部装在一个 app（`MacWidgets.app`）里。

- `App/`：app 本体；新增菜单栏工具时在 `AppDelegate`、`MacWidgetsApp` 和 `GeneralSettings` 里各加一处，并用 `MenuBarExtra(isInserted:)`，否则图标被移除时整个 app 会退出
- `Widgets/`：桌面小组件（`WidgetExtension` target），新增时在 `MacWidgetsBundle` 里加一处
- `Shared/`：不含界面的代码，app、桌面小组件和测试共用
- `Tests/`：单元测试

## 设置

app 平时在后台运行，只有设置窗口打开时才显示 Dock 图标、出现在 ⌘Tab 里。用 Spotlight 打开 MacWidgets 就会显示设置窗口；开机自动启动时不弹出。

「通用」页管理菜单栏项目、开机启动和退出，每个工具另有一页；点桌面小组件会打开它自己的那一页。新增工具时，在 `App/Settings/SettingsPage.swift` 加一项，再在 `AppDelegate` 的 `settings(for:)` 里给出页面内容。

## 工具

### 翻译（菜单栏）

<img src="docs/screenshots/translate.png" width="280" alt="翻译截图">

点图标打开面板，上方输入词或短语，下方显示译文，停止输入后自动翻译。默认中文译成英文，其他语言译成中文，两边都可以手动选语言。

用 Apple 的本机翻译，免费，文字不上传；第一次使用要在设置里下载语言包。

中英互译时，译文下面还会显示系统词典里的义项、例句和同义词，需要先在「词典」app 的设置里勾选「牛津英汉汉英词典」。公开的词典接口不能指定词典，所以 `App/Translate/SystemDictionary.swift` 用了未公开的函数；macOS 更新后如果释义不再出现，先查这里。

### 世界时钟（桌面小组件）

<img src="docs/screenshots/world-clock.png" width="170" alt="世界时钟截图">

小号组件，显示 3 个城市的时间；名称下的小字是和 UTC 的时差，日期和本机不同时标出「昨天」或「明天」。名称的颜色表示时间比本机快（绿色）还是慢（红色）。右键「编辑小组件」可以选择城市、24 或 12 小时制，以及显示城市名字还是时区代码（如 NZDT、EST，随夏令时变化）。

要增加城市，改 `Shared/WorldClock/City.swift`，名字和代码都要写。小组件的选项只用文本等基本类型：app 没有开发者团队签名，`AppEnum` 选项会读取失败并退回默认值。


### 美股时钟（桌面小组件）

<img src="docs/screenshots/us-market.png" width="170" alt="美股时钟截图">

小号组件，用文字显示离下一次开盘或收盘还有多久，日期是所属交易日，下面是当前交易日的进度条，分夜盘、盘前、盘中、盘后四段。交易日从前一晚 21:00（纽约时间）的夜盘开始；非交易日进度条变灰。

- 时段按 Nasdaq / NYSE Arca 的 23/5 交易时间，写在 `Shared/USMarket/MarketSchedule.swift`；交易所改时间时改这里。
- 假期和提前收盘日每 12 小时从 [NYSE 日历](https://www.nyse.com/trade/hours-calendars)读取；读取失败时用上次的结果，再不行就用 `MarketCalendar` 里的规则推算。

### 骑行天气（桌面小组件）

<img src="docs/screenshots/ride.png" width="170" alt="骑行天气截图">

小号组件，显示今明两天是否适合骑车。只看当地 7 点到 19 点，今天只算剩下的时间；预报有雨、降雨概率达到 50%、风速达到 30 km/h 或阵风达到 50 km/h，就提示「不宜骑车」，并把原因标红。标准写在 `Shared/Ride/RideAdvice.swift` 的 `RideLimits`。

- 位置由 app 在启动和唤醒 Mac 时获取，写入 `~/Library/Application Support/MacWidgets/` 给小组件读，精确到约 1 公里；需要允许 MacWidgets 使用定位。app 没有开发者团队签名，重新构建安装后系统可能会再问一次。
- 数据来自 [Open-Meteo](https://open-meteo.com/)，免费、不用密钥，大约每 8 小时更新一次。读取失败时用上次的预报，1 小时后重试。城市名右边会显示出错原因：「无法定位」「无法读取天气」「更新失败」，或预报超过 12 小时的「数据较旧」。

### AI 用量（桌面小组件）

<img src="docs/screenshots/usage.png" width="170" alt="AI 用量截图">

小号组件，上面一行是 Claude，下面一行是 ChatGPT；每行两个圆环依次是当前会话（5 小时）和每周用量，下面是重置时间。图标上出现红色感叹号表示更新失败，显示的是旧数据。点组件打开设置，可以立即刷新，或把默认的每 15 分钟刷新改成 5 到 60 分钟或仅手动。

- 小组件在沙盒里不能运行命令，所以由 app 查询，写入 `~/Library/Application Support/MacWidgets/` 给小组件读。app 没有运行时数据不会更新。
- Claude：运行本机的 `claude -p "/usage" --output-format json` 并解析输出。
- ChatGPT：运行 ChatGPT app 自带的 `codex app-server`，读取 `account/rateLimits/read`。这是 Codex 的用量限制，不是普通聊天的消息限制。
- 两者都不消耗 token，也不读取登录凭证。它们更新后格式可能变化；更新失败时，先看设置里的错误信息，再改 `Shared/Usage/` 里对应的文件。
- 系统限制小组件每天的刷新次数，间隔设得很短时，显示可能会晚一些。

## 构建

```bash
xcodebuild -project MacWidgets.xcodeproj -scheme MacWidgets -derivedDataPath build test
```

## 安装

增删小组件，或改了它们的选项、默认值、名称后，先把 `CURRENT_PROJECT_VERSION` 加 1，否则系统会继续用缓存的旧信息。构建时系统就会按版本号记下组件列表，所以加 1 之后如果又增删了组件，要再加一次。

替换 `/Applications/MacWidgets.app` 前，先退出 app 并结束旧的小组件进程，否则系统会拿旧进程对新版本，刷新失败：

```bash
pkill -f "MacWidgets.*WidgetExtension"
```
