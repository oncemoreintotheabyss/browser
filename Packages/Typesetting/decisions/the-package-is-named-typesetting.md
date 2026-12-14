# The package is named `Typesetting`

A module named `Text` would hide SwiftUI's `Text` view in every file that imported both, and SwiftUI is the app's UI framework.
`Typesetting` says what the package does (fonts, shaping, line breaking) and no type of that name exists in Foundation, SwiftUI, CoreText, or CoreGraphics (checked against the macOS 27.2 SDK's Swift interfaces; SwiftUI has `TypesettingLanguage`, which is a different name).
Rejected: `TextShaping` (shaping is a third of it), `TextLayout` (reads as a layout mode, and Layout is another package), `Typography` (the craft, not the mechanism).
Type names avoid the SDK's too: no `TextStyle` or `WritingDirection`, both of which SwiftUI or Foundation declare.
