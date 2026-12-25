# macos-widgets

自用的 macOS 小工具，全部装在一个 app（`MacWidgets.app`）里。

- `App/`：app 本体；新增菜单栏工具时在 `AppDelegate`、`MacWidgetsApp` 和 `SettingsView` 里各加一处，并用 `MenuBarExtra(isInserted:)`，否则图标被移除时整个 app 会退出
- `Widgets/`：桌面小组件（`WidgetExtension` target），新增时在 `MacWidgetsBundle` 里加一处
- `Shared/`：不含界面的代码，app、桌面小组件和测试共用
- `Tests/`：单元测试

## 设置

app 平时在后台运行，只有设置窗口打开时才显示 Dock 图标、出现在 ⌘Tab 里。用 Spotlight 打开 MacWidgets 就会显示设置窗口，可以开关菜单栏项目、调整选项、设置开机启动或退出 app；开机自动启动时不弹出。

## 工具

### Claude 用量（菜单栏）

显示 Claude 订阅用量，默认格式为 `5 小时% · 每周%`，每 5 分钟刷新，两者都可以在设置里改。隐藏时停止查询。

运行本机的 `claude -p "/usage" --output-format json` 并解析输出，不消耗 token，也不读取登录凭证。
输出是给人看的文本，Claude Code 更新后格式可能变化；解析失败时菜单栏会显示 ⚠︎，修改 `Shared/ClaudeUsage/UsageSnapshot.swift` 即可。

### 翻译（菜单栏）

点图标打开面板，上方输入词或短语，下方显示译文，停止输入后自动翻译。默认中文译成英文，其他语言译成中文，两边都可以手动选语言。

用 Apple 的本机翻译，免费，文字不上传；第一次使用要在设置里下载语言包。

中英互译时，译文下面还会显示系统词典里的义项、例句和同义词，需要先在「词典」app 的设置里勾选「牛津英汉汉英词典」。公开的词典接口不能指定词典，所以 `App/Translate/SystemDictionary.swift` 用了未公开的函数；macOS 更新后如果释义不再出现，先查这里。

### 世界时钟（桌面小组件）

小号组件，显示 4 个城市的 24 小时制时间；日期和本机不同时标出「昨天」或「明天」。右键「编辑小组件」选择城市。

要增加城市，改 `Shared/WorldClock/City.swift`。小组件的选项只用文本等基本类型：app 没有开发者团队签名，`AppEnum` 选项会读取失败并退回默认值。


### 美股时钟（桌面小组件）

小号组件，24 小时环形表盘（纽约时间，正午在上）按颜色分出夜盘、盘前、盘中、盘后和休市，数字是各时段的开始时间，下面是当前时段的倒计时。

- 时段按 Nasdaq / NYSE Arca 的 23/5 交易时间，写在 `Shared/USMarket/MarketSchedule.swift`；交易所改时间时改这里。
- 假期和提前收盘日每 12 小时从 [NYSE 日历](https://www.nyse.com/trade/hours-calendars)读取；读取失败时用上次的结果，再不行就用 `MarketCalendar` 里的规则推算。

## 构建

```bash
xcodebuild -project MacWidgets.xcodeproj -scheme MacWidgets -derivedDataPath build test
```

## 安装

增删小组件，或改了它们的选项、默认值、名称后，先把 `CURRENT_PROJECT_VERSION` 加 1，否则系统会继续用缓存的旧信息。

替换 `/Applications/MacWidgets.app` 前，先退出 app 并结束旧的小组件进程，否则系统会拿旧进程对新版本，刷新失败：

```bash
pkill -f "MacWidgets.*WidgetExtension"
```
