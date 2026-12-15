<p align="center"><img src="docs/icon.png" width="96" alt="MagicZoom"></p>
<h1 align="center">MagicZoom</h1>
<p align="center">在妙控鼠标上，像用触控板一样双指无级缩放。</p>
<p align="center"><a href="README.md">English</a> · <b>简体中文</b> · <a href="https://github.com/QI-Tony/MagicZoom/releases/latest">最新版本</a> · <a href="LICENSE">MIT</a></p>

MagicZoom 常驻 macOS 菜单栏。把指针移到照片、PDF 或网页上，双指张开放大，捏合缩小。无需按住键盘或按下鼠标。

## 下载安装包

需要 **macOS 14 或更高版本**及支持多点触控的 Apple 妙控鼠标。在屏幕左上角打开 **苹果菜单 → 关于本机**，按下表选择。

| “关于本机”显示的内容 | 对应安装包 |
| --- | --- |
| 芯片为 Apple M 系列 | [**下载 Apple Silicon 版**](https://github.com/QI-Tony/MagicZoom/releases/latest/download/MagicZoom-AppleSilicon.dmg) |
| 处理器为 Intel | [**下载 Intel 版**](https://github.com/QI-Tony/MagicZoom/releases/latest/download/MagicZoom-Intel.dmg) |

[SHA-256 校验值](https://github.com/QI-Tony/MagicZoom/releases/latest/download/SHA256SUMS.txt) · [更新记录](CHANGELOG.md)

## 首次使用

1. 先退出旧版本。打开 DMG，把 **MagicZoom** 拖到 **应用程序**，推出磁盘映像，再从“应用程序”打开。
2. 公开版本使用本地临时签名，**未经 Apple 公证**。若系统阻止打开，请阅读 [Apple 的说明](https://support.apple.com/zh-cn/102445)，确认信任来源后再决定是否打开。也可以按下文从源码编译。
3. 分别点击两项权限旁的“授权”。**输入监控**用于读取鼠标触点。**辅助功能**（部分系统称为“设备控制与数据访问”）用于发送缩放手势和可选的滚动抑制。如果没有弹窗，在“系统设置 → 隐私与安全性”中启用 MagicZoom，再退出并重新打开。
4. 显示“已就绪”后，把指针移到“缩放测试”的山景图上。将两根手指轻放在鼠标表面，不要按下。慢慢张开，观察左上角的百分比是否增加，再捏合缩小。也可以打开“预览”中的照片试试。

关闭窗口后，点击菜单栏的放大镜加号图标，可暂停、重新打开窗口或退出。界面提供简体中文和英语，跟随 macOS 的语言偏好。

## 调整手感

- **缩放灵敏度**可在 0.3× 到 2.5× 之间调节，建议先用默认的 1.0×。
- **偏好设置**可以开启捏合时抑制滚动、登录时启动，或指定在哪些应用里停用缩放。
- **触点**表示当前检测到的手指数，**捏合**表示本次启动以来识别到的手势次数。测试图百分比只在视图收到实际缩放事件后变化。

| 遇到的问题 | 建议 |
| --- | --- |
| 触点一直为 0 | 检查输入监控，退出再打开，或重新连接鼠标。更新后可能需要重新授权。 |
| 触点为 2，捏合次数不变 | 让两指向相反方向移动。单指静止或两指平移可能被过滤。 |
| 捏合次数增加，图片不动 | 把指针留在测试图上，检查第二项权限。 |
| 测试图正常，其他应用没有响应 | 检查停用列表，并确认该应用支持原生捏合手势。缩放范围和中心由应用决定。 |

MagicZoom 使用未公开的多点触控接口和手势字段，系统更新可能影响兼容性。识别出捏合前，页面仍可能滚动。捏合过程中，抑制滚动也可能短暂影响另一台设备。Intel 版已通过 Rosetta 启动检查，尚未在 Intel 真机及所有 macOS 版本上测试。

## 隐私与卸载

触点在本机内存中实时处理。MagicZoom 不订阅键盘事件，不保存触摸轨迹，也不联网。仅在本地保存偏好和停用应用的标识。卸载时，从菜单栏退出应用，将它移到废纸篓并撤销相关权限。

## 从源码编译

需要 Xcode 命令行工具和较新的 macOS SDK，无需安装第三方依赖。

```sh
git clone https://github.com/QI-Tony/MagicZoom.git
cd MagicZoom
./build.sh
open "build/$(uname -m)/MagicZoom.app"
```

脚本会检查手势识别、AppKit 事件和中英文资源，分别生成 `build/arm64` 和 `build/x86_64` 下的应用。运行 `./package.sh` 可在 `build/release` 生成两个 DMG 和校验文件。

## 反馈和许可

[提交问题](https://github.com/QI-Tony/MagicZoom/issues/new)时，请提供 macOS 版本、Mac 芯片、鼠标型号、受影响的应用和测试图的表现，避免上传私人信息。

[MIT 许可证](LICENSE) · [技术参考](docs/REFERENCES.md)。MagicZoom 是独立项目，与 Apple 无隶属关系。
