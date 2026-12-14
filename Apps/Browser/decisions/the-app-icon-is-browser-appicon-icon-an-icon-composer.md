# The app icon is `Browser/AppIcon.icon`, an Icon Composer file (a folder with `icon.json` and SVG layers in `Assets/`), the format the 27 SDKs build for both macOS and iOS/iPadOS from one design (`"squares" : "shared"`); `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon` names it, and the folder-synchronized group puts it in the target

Checked: the build makes `AppIcon.icns` and `Assets.car`, and the rendered icon shows the globe on the gradient.
Design: an original, slightly tilted wireframe globe in white (a glass layer) on a pink, purple, and blue linear gradient (an SVG layer, because the gradient has three stops).
Not the SF Symbol `globe.desk` the issue (290) asked for: Apple's Human Interface Guidelines prohibit using SF Symbols, or images confusingly similar to them, in app icons, logos, or other trademark use ([SF Symbols](https://developer.apple.com/design/human-interface-guidelines/sf-symbols)).
The owner chose the original globe.
Rejected: an asset catalog `AppIcon.appiconset` (the older form, no layers or Liquid Glass), and tracing any SF Symbol.
Edit it with Icon Composer (in Xcode's Applications folder).
The name stays `Browser`.
