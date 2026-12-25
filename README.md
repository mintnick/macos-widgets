# macos-widgets

自用的 macOS 小工具，全部装在一个 app（`MacWidgets.app`）里。

- `App/`：app 本体，每个工具一个文件夹；新增时在 `AppDelegate`、`MacWidgetsApp` 和 `SettingsView` 里各加一处
- `Shared/`：不含界面的代码，以后可以和桌面小组件共用
- `Tests/`：单元测试

新增桌面小组件时，再加一个 `WidgetExtension` target，所有桌面小组件都放在里面。

## 设置

app 在后台运行，不显示 Dock 图标。点菜单栏面板里的「设置…」，或用 Spotlight 再次打开 MacWidgets，就会显示设置窗口；开机自动启动时不弹出。可以开关各菜单栏项目、调整选项、设置开机启动。

## 工具

### Claude 用量（菜单栏）

显示 Claude 订阅用量，默认格式为 `5 小时% · 每周%`，每 5 分钟刷新，两者都可以在设置里改。隐藏时停止查询。

运行本机的 `claude -p "/usage" --output-format json` 并解析输出，不消耗 token，也不读取登录凭证。
输出是给人看的文本，Claude Code 更新后格式可能变化；解析失败时菜单栏会显示 ⚠︎，修改 `Shared/ClaudeUsage/UsageSnapshot.swift` 即可。

## 构建

```bash
xcodebuild -project MacWidgets.xcodeproj -scheme MacWidgets -derivedDataPath build test
```
