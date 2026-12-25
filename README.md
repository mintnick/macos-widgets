# macos-widgets

自用的 macOS 小工具，都放在 `MacWidgets.xcodeproj` 里，每个 app 一个 target。

- `ClaudeUsage/`：菜单栏显示 Claude 订阅用量，格式为 `5 小时% · 每周%`，每 5 分钟刷新；低于 50% 绿色，50–79% 橙色，80% 起红色
- `Shared/`：各 app 和 widget 共用的代码

## ClaudeUsage 的数据来源

运行本机的 `claude -p "/usage" --output-format json` 并解析输出，不消耗 token，也不读取登录凭证。
输出是给人看的文本，Claude Code 更新后格式可能变化；解析失败时菜单栏会显示 ⚠︎，修改 `Shared/UsageSnapshot.swift` 即可。

## 构建

```bash
xcodebuild -project MacWidgets.xcodeproj -scheme ClaudeUsage -derivedDataPath build test
```
