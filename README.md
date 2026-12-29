<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/brand/lockup-dark.svg" />
    <img src=".github/brand/lockup-light.svg" width="360" alt="AI off day" />
  </picture>
</h1>

<p align="center"><b>AI is off duty. Take the human lane.</b><br/>AI 今日休班，请走人工通道。</p>

![AI off day — Human lane](assets/human-lane.png)

Choose a few days each week to write your own emails, read or code. When you open a selected AI app, a blue road sign points you back to your work. Need a hand? Let it through for five minutes, half an hour or the rest of the day.

每周挑几天，自己写邮件、读文章、敲代码。到了停问日，这款 macOS 菜单栏工具会在你打开选定的 AI 应用时竖起一块蓝色路牌。想继续用？可以放行 5 分钟、30 分钟，或直到今天结束。

<p align="center"><a href="https://github.com/SonghaiFan/ai-off-day/releases/latest"><b>Download for macOS / 下载公证版</b></a> · macOS 14+ · Apple silicon &amp; Intel</p>

<p align="center"><a href="docs/usage.md">使用说明</a> · <a href="docs/brand.md">Brand / 品牌素材</a> · <a href="docs/releasing.md">Release guide / 发布指南</a> · <a href="SECURITY.md">Privacy &amp; security / 隐私与安全</a></p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/preview-dark.png" />
    <img src="assets/preview.png" width="346" alt="AI off day menu with Tuesday, Thursday and Saturday selected and sample tools" />
  </picture>
</p>

## Quick Start / 本地运行

Use macOS 14 or later with Xcode and Swift 5.10 or later. The interface is in Simplified Chinese. No account, API key or third-party package is required.

需要 macOS 14 或更高版本、Xcode 和 Swift 5.10 以上。界面为简体中文，无需账号、API 密钥或第三方依赖。

```sh
./Scripts/build.sh
open "dist/AI off day.app"
```

No days are selected initially. Use the menu bar icon to preview the reminder before choosing weekdays. Apps hide by default. Opting into quit and restore can interrupt work. Reopening an app may not recover its session.

首次运行默认不选日期。点击菜单栏人头像可先预览全屏提醒。默认只隐藏窗口。按应用启用「退出并恢复」可能中断工作，重新打开应用不保证恢复原会话。

## Architecture & Structure / 技术栈与目录结构

SwiftUI draws the menu and reminder. AppKit watches foreground changes. A local process snapshot detects new terminal tools by name. These signals cannot confirm that a model was called.

SwiftUI 绘制菜单与提醒，AppKit 监听前台应用切换，终端检测通过本机进程快照匹配名称。检测结果不能证明发生了模型调用。

| Path / 路径 | Responsibility / 职责 |
| --- | --- |
| [Sources/Core](Sources/Core) | Weekdays, exceptions and cooldowns / 日程、临时允许与冷却 |
| [Sources/AIOffDay](Sources/AIOffDay) | Menu, focus, reminders and restoration / 菜单、焦点、全屏提醒与应用恢复 |
| [Tests](Tests) | Policy tests, dashboard rendering and a disposable Mac app / 规则、界面渲染与独立测试应用 |
| [Resources](Resources) | Icon Composer source and bundled ICNS / 图标源文件与应用图标 |

## Development & Testing / 开发与测试

Run on an unlocked Mac. The integration tests launch a fixture app, change focus and briefly cover the screen. The preview uses sample data.

请在已解锁的 Mac 上运行。集成测试会启动独立测试应用、切换焦点并短暂显示全屏提醒。预览图使用模拟数据。

```sh
swift build
./Scripts/test.sh
UNIVERSAL=1 OUTPUT_DIR=dist/universal ./Scripts/build.sh
```

## Contributing / 参与贡献

Fork the repository, branch from `main`, run the checks above and open a pull request with reproduction steps. Use fictional examples for screenshots and process lists.

Fork 仓库，从 `main` 创建分支，运行上述检查，再提交附有复现步骤的 PR。截图与进程列表请使用虚构示例。

## License / 许可证

[MIT](LICENSE) · Songhai Fan

<!-- series-footer:start -->

<p align="center">
<a href="https://github.com/SonghaiFan/her-os"><picture data-monochrome="her-os"><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/her-os-dark.png"><img src="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/her-os.png" width="32" height="32" alt="her-os" title="her-os" /></picture></a>&nbsp;
  <a href="https://github.com/SonghaiFan/leftopen"><picture data-monochrome="leftopen"><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/leftopen-dark.png"><img src="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/leftopen.png" width="32" height="32" alt="LeftOpen" title="LeftOpen" /></picture></a>&nbsp;
  <a href="https://github.com/SonghaiFan/token-flow"><picture data-monochrome="token-flow"><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/token-flow-dark.png"><img src="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/token-flow.png" width="32" height="32" alt="Token Flow" title="Token Flow" /></picture></a>&nbsp;
  <a href="https://github.com/SonghaiFan/aboard"><picture data-monochrome="aboard"><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/aboard-dark.png"><img src="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/aboard.png" width="32" height="32" alt="Aboard" title="Aboard" /></picture></a>&nbsp;
  <a href="https://github.com/SonghaiFan/roc-ui"><picture data-monochrome="roc"><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/roc-dark.png"><img src="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/roc.png" width="32" height="32" alt="ROC" title="ROC" /></picture></a>&nbsp;
  <a href="https://github.com/SonghaiFan/structured-text"><picture data-monochrome="structured-text"><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/structured-text-dark.png"><img src="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/structured-text.png" width="32" height="32" alt="Structured Text" title="Structured Text" /></picture></a>&nbsp;
  <a href="https://github.com/SonghaiFan/tasty-text"><picture data-monochrome="tasty-text"><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/tasty-text-dark.png"><img src="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/tasty-text.png" width="32" height="32" alt="Tasty Text" title="Tasty Text" /></picture></a>&nbsp;
  <a href="https://github.com/SonghaiFan/ai-off-day"><picture data-monochrome="ai-off-day"><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/ai-off-day-dark.png"><img src="https://raw.githubusercontent.com/SonghaiFan/SonghaiFan/main/assets/series/ai-off-day.png" width="32" height="32" alt="AI off day" title="AI off day" /></picture></a>
</p>

<p align="center"><sub>Franklin series · Made by <a href="https://github.com/SonghaiFan">Songhai Fan</a></sub></p>

<!-- series-footer:end -->

<p align="right">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/brand/frank-signature-dark.svg" />
    <img src=".github/brand/frank-signature-light.svg" width="72" alt="Frank" />
  </picture>
</p>
