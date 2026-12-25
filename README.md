# macos-widgets

自用的 macOS 小工具，全部装在一个 app（`MacWidgets.app`）里。

- `App/`：app 本体，每个工具一个文件夹；新增时在 `AppDelegate`、`MacWidgetsApp` 和 `SettingsView` 里各加一处
- `Widgets/`：桌面小组件（`WidgetExtension` target），新增时在 `MacWidgetsBundle` 里加一处
- `Shared/`：不含界面的代码，app、桌面小组件和测试共用
- `Tests/`：单元测试

## 设置

app 在后台运行，不显示 Dock 图标。点菜单栏面板里的「设置…」，或用 Spotlight 再次打开 MacWidgets，就会显示设置窗口；开机自动启动时不弹出。可以开关各菜单栏项目、调整选项、设置开机启动。

## 工具

### Claude 用量（菜单栏）

显示 Claude 订阅用量，默认格式为 `5 小时% · 每周%`，每 5 分钟刷新，两者都可以在设置里改。隐藏时停止查询。

运行本机的 `claude -p "/usage" --output-format json` 并解析输出，不消耗 token，也不读取登录凭证。
输出是给人看的文本，Claude Code 更新后格式可能变化；解析失败时菜单栏会显示 ⚠︎，修改 `Shared/ClaudeUsage/UsageSnapshot.swift` 即可。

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
