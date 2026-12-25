# macos-widgets

自用的 macOS 小工具，全部装在一个 app（`MacWidgets.app`）里。

- `App/`：app 本体，每个工具一个文件夹，在 `MacWidgetsApp.swift` 里注册
- `Shared/`：不含界面的代码，以后可以和桌面小组件共用
- `Tests/`：单元测试

新增桌面小组件时，再加一个 `WidgetExtension` target，所有桌面小组件都放在里面。

## 工具

### Claude 用量（菜单栏）

显示 Claude 订阅用量，格式为 `5 小时% · 每周%`，每 5 分钟刷新。

运行本机的 `claude -p "/usage" --output-format json` 并解析输出，不消耗 token，也不读取登录凭证。
输出是给人看的文本，Claude Code 更新后格式可能变化；解析失败时菜单栏会显示 ⚠︎，修改 `Shared/ClaudeUsage/UsageSnapshot.swift` 即可。

## 构建

```bash
xcodebuild -project MacWidgets.xcodeproj -scheme MacWidgets -derivedDataPath build test
```
