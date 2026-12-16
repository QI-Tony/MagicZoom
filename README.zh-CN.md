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
2. 从 0.3.1 起，GitHub 正式版使用 Developer ID 签名并通过 Apple 公证。首次打开时，macOS 仍可能询问是否打开从互联网下载的应用。如有疑问，请核对 [SHA-256 校验值](https://github.com/QI-Tony/MagicZoom/releases/latest/download/SHA256SUMS.txt)。
3. 点击屏幕顶部菜单栏的**放大镜加号图标**，分别点击两项权限旁的“授权”。**输入监控**用于读取鼠标触点。**辅助功能**（部分系统称为“设备控制与数据访问”）用于发送缩放手势和可选的滚动抑制。如果系统没有再次弹窗，MagicZoom 会打开对应的权限设置页。请在列表中开启 MagicZoom。若列表中找不到它，点击下拉面板里的“在访达中显示”，把选中的应用拖进列表，或点“+”添加。授权后退出并重新打开 MagicZoom。
4. 显示“已就绪”后，点击下拉面板中的“缩放测试”，把指针移到山景图上。将两根手指轻放在鼠标表面，不要按下。慢慢张开，观察左上角的百分比是否增加，再捏合缩小。也可以打开“预览”中的照片试试。

从 0.3.0 开始，MagicZoom 启动时只在菜单栏显示图标。左键或右键点击图标都能展开或收起同一个面板。你可以在面板里开关缩放、调节灵敏度，或进入“缩放测试”或“偏好设置”。点击面板外部即可收起。要停止运行，请点“退出 MagicZoom”。如果你使用 0.2.0，请在菜单里选“打开 MagicZoom…”进入旧版窗口。界面提供简体中文和英语，跟随 macOS 的语言偏好。

**升级提示**　如果权限开关已打开，重启后仍提示未授权，请退出 MagicZoom。在对应权限页选中 MagicZoom，用“−”移除旧条目，再用“+”添加“应用程序”里的新版，开启权限后重新打开。从 0.3.0 或更早版本升级会更换签名身份。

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

本地构建默认使用临时签名。若要发布正式签名版，请将环境变量 `SIGN_IDENTITY` 设为 Developer ID Application 签名身份，将 `NOTARY_PROFILE` 设为通过 `xcrun notarytool store-credentials` 保存的钥匙串配置名。运行 `./notarize.sh` 构建、签名并提交两个 DMG，附加公证凭证并验证。若两个包都已提交后流程中断，可在原目录运行 `./notarize.sh --resume`，期间不要重新构建。验证成功并生成最终校验文件后再发布。

## 反馈和许可

[提交问题](https://github.com/QI-Tony/MagicZoom/issues/new)时，请提供 macOS 版本、Mac 芯片、鼠标型号、受影响的应用和测试图的表现，避免上传私人信息。

[MIT 许可证](LICENSE) · [技术参考](docs/REFERENCES.md)。MagicZoom 是独立项目，与 Apple 无隶属关系。
