<p align="center"><img src="docs/icon.png" width="96" alt="MagicZoom"></p>
<h1 align="center">MagicZoom</h1>
<p align="center">Pinch to zoom on your Magic Mouse, just like on a trackpad.</p>
<p align="center"><b>English</b> · <a href="README.zh-CN.md">简体中文</a> · <a href="https://github.com/QI-Tony/MagicZoom/releases/latest">Latest release</a> · <a href="LICENSE">MIT</a></p>

MagicZoom lives in the macOS menu bar. Point at a photo, PDF, or webpage, then spread two fingers on your mouse to zoom in or pinch them together to zoom out. No modifier key or mouse click is needed.

## Download

Requires **macOS 14 or later** and an Apple Magic Mouse with a Multi-Touch surface. Choose **Apple menu → About This Mac** to identify your Mac.

| About This Mac shows | Download |
| --- | --- |
| Chip · Apple M series | [**Apple Silicon DMG**](https://github.com/QI-Tony/MagicZoom/releases/latest/download/MagicZoom-AppleSilicon.dmg) |
| Processor · Intel | [**Intel DMG**](https://github.com/QI-Tony/MagicZoom/releases/latest/download/MagicZoom-Intel.dmg) |

[SHA-256 checksums](https://github.com/QI-Tony/MagicZoom/releases/latest/download/SHA256SUMS.txt) · [Release notes](CHANGELOG.md)

## First launch

1. Open the DMG, drag **MagicZoom** into **Applications**, eject the disk image and open the installed copy. Quit any older copy first.
2. Starting with 0.3.1, official GitHub downloads are signed with Developer ID and notarized by Apple. macOS may ask you to confirm the first launch. Check the [release checksums](https://github.com/QI-Tony/MagicZoom/releases/latest/download/SHA256SUMS.txt) if in doubt.
3. Click the **magnifying glass with a plus sign** in the macOS menu bar, then click **Allow** beside each permission. **Input Monitoring** lets MagicZoom read finger positions. **Accessibility** (called **Device Control and Data Access** on some versions) lets it send zoom gestures and optionally suppress scrolling. If macOS does not prompt again, MagicZoom opens the relevant page in **System Settings → Privacy & Security**. Turn on MagicZoom there. If it is missing, use **Show in Finder** in the popover and drag the selected app into the permission list or add it with **+**. Quit and reopen MagicZoom after granting access.
4. Once the status reads **Ready**, select **Test Zoom** in the dropdown and point at the mountain scene. Place two fingers on the mouse without pressing down and move them apart. The percentage should increase. Pinch inward to reverse direction. Try the same gesture over a photo in Preview.

Since version 0.3.0, MagicZoom starts in the menu bar without a separate window. Left-click or right-click its icon to open or close the same panel. You can toggle zoom, adjust sensitivity, or open **Test Zoom** and **Preferences** in place. Click outside to dismiss the panel. To stop the app, choose **Quit MagicZoom**. If you use 0.2.0, choose **Open MagicZoom…** from the menu to access the same controls in a window. The interface follows your macOS language preference and includes English and Simplified Chinese.

**After an update:** If a permission is on but MagicZoom still asks for it after a restart, quit MagicZoom. In the affected privacy pane, remove only its old entry with **−**, then use **+** to select the updated copy in Applications. Enable it and reopen the app. Upgrading from 0.3.0 or earlier changes the signing identity.

## Tune the gesture

- **Sensitivity** changes zoom speed from 0.3× to 2.5×. Start at 1.0×.
- **Preferences** lets you suppress scrolling during a pinch, open at login, or exclude individual apps.
- **Touches** shows the active finger count. **Pinches** counts recognized gestures during the current session. The image percentage only changes when the view receives a magnification event.

| Symptom | What to try |
| --- | --- |
| Touches stays at zero | Check Input Monitoring, relaunch, and reconnect the mouse. Updates may require granting permissions again. |
| Two touches but no pinch | Move both fingers in opposite directions. A resting finger or parallel swipe can be filtered out. |
| Pinches increase but the image stays still | Keep the pointer over the image and check the second permission. |
| Zoom works only in some apps | Check the exclusion list and whether the app handles native magnification gestures. Zoom limits and anchoring vary. |

MagicZoom uses undocumented multitouch interfaces and gesture fields. macOS updates may affect compatibility. Scrolling can begin before a pinch is recognized. During a pinch, scroll suppression can also affect another device. The Intel build has been checked under Rosetta. Physical Intel hardware and every macOS version have not been tested.

## Privacy

Touch positions are processed in memory. MagicZoom does not subscribe to keyboard events, save touch histories, or use the network. Settings and excluded app identifiers are stored on your Mac. To uninstall, quit the menu bar app, remove it from Applications, and revoke its permissions.

## Build from source

Install Xcode Command Line Tools with a recent macOS SDK. No third-party packages are required.

```sh
git clone https://github.com/QI-Tony/MagicZoom.git
cd MagicZoom
./build.sh
open "build/$(uname -m)/MagicZoom.app"
```

The build runs gesture, AppKit event, and localization checks, then creates separate apps under `build/arm64` and `build/x86_64`. Run `./package.sh` to rebuild both disk images and their checksums in `build/release`.

Local builds use ad-hoc signing by default. For a signed release, set `SIGN_IDENTITY` to your Developer ID Application identity and `NOTARY_PROFILE` to a keychain profile created with `xcrun notarytool store-credentials`. Run `./notarize.sh` to build, sign, submit, staple and verify both DMGs. If interrupted after both submissions, run `./notarize.sh --resume` from the same checkout without rebuilding. Publish only after successful verification and checksum generation.

## Feedback and license

[Report an issue](https://github.com/QI-Tony/MagicZoom/issues/new) with your macOS version, Mac chip, Magic Mouse model, affected app, and what you saw in Test Zoom. Please omit private information.

[MIT License](LICENSE) · [Technical references](docs/REFERENCES.md). MagicZoom is an independent project unaffiliated with Apple.
