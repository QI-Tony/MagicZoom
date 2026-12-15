# Technical references

- [Apple’s Mac gesture guide](https://support.apple.com/en-us/102482) describes the gestures supported by macOS.
- [MultitouchSupport declarations](https://github.com/lauschue/Remotastic/blob/main/MultitouchSupport.h) document the contact layout and device functions used to interpret touch frames.
- [Magic Pinch](https://github.com/zchengb/magic-pinch) is a related GPL-3.0 project consulted for device family IDs, contact phases and magnification event field numbers. MagicZoom does not bundle that app or its source.

MagicZoom keeps its private interface declarations in `Sources/Mouse.c`. The Swift recognizer compares changes in two-finger separation with midpoint drift. The test image responds to AppKit events independently of the recognizer. When testing a new macOS version, check both the gesture counter and the image percentage.
