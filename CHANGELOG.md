# Changelog · 更新记录

## 0.3.1 · 2026-12-16

- Both Apple Silicon and Intel builds now use Developer ID signing and the hardened runtime. Each signed DMG includes its Apple notarization ticket.
- Apple Silicon 和 Intel 版均已使用 Developer ID 正式签名并启用强化运行时。两个 DMG 都已签名并附带 Apple 公证凭证。
- When upgrading from an earlier build, you may need to grant Input Monitoring and Accessibility again. Gestures and menu bar controls are unchanged.
- 从旧版升级时，可能需要重新授予输入监控和辅助功能权限。手势和菜单栏操作保持不变。

## 0.3.0 · 2026-12-15

- Left-click or right-click the menu bar icon to toggle the same popover for zoom controls, testing and preferences. MagicZoom no longer opens a separate window at launch.
- 左键或右键点击菜单栏图标，都能展开和收起同一个面板，在其中开关缩放、调节灵敏度、测试手势和管理偏好。启动时不再弹出独立窗口。
- If a permission request does not take effect, MagicZoom opens the matching System Settings page. **Show in Finder** locates the running copy.
- 当权限请求未生效时，MagicZoom 会打开对应的系统设置页。点击“在访达中显示”可找到当前运行的副本。

## 0.2.0 · 2026-12-15

First public release. 首个公开版本。

- Separate Apple Silicon and Intel installers. 为 M 系列和 Intel Mac 分别提供 DMG。
- English and Simplified Chinese interface, menus and permission descriptions. 界面、菜单和权限说明支持中英文。
- Built-in zoom test, adjustable sensitivity, per-app exclusions and optional scroll suppression. 内置缩放测试，支持调整灵敏度、按应用停用和捏合时抑制滚动。

The public build uses a new bundle identifier. Quit the local prototype before installing. Permissions and settings may need to be configured again.

公开版使用新的应用标识。请先退出本地原型，安装后可能需要重新授权和设置偏好。
