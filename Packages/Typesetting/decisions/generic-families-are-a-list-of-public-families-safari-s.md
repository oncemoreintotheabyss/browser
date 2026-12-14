# Generic families are a list of public families, Safari's defaults first

`GenericFontFamily.candidateFamilyNames` gives each generic family an ordered list; the first that is installed is used.
`serif` is Times, `sans-serif` Helvetica, `monospace` Courier, `cursive` Apple Chancery (Snell Roundhand on iOS), `fantasy` Papyrus, as in Safari, so that a page drawn here and by the WebKit oracle starts from the same faces.
`math` is STIX Two Math and `emoji` is Apple Color Emoji.
A request that names nothing installed gets `serif`.

`system-ui` and `ui-sans-serif` are San Francisco itself: `DisplayList.FontSource.systemUI(isItalic:)`, made with `CTFontCreateUIFontForLanguage(.system)` (its PostScript name, `.SFNS-Regular`, is private and `CTFontCreateWithName` refuses it), the requested weight as its `wght` axis, italic when slanted text was asked for.
The run reader maps runs in it back to the requested font by the name CoreText reports, and names a fallback CoreText makes to a private `.SF` face as `systemUI` too.
`ui-serif`, `ui-monospace`, and `ui-rounded` should be New York, SF Mono, and SF Pro Rounded, but CoreText has no public way to those designs (AppKit, UIKit, and SwiftUI reach them through descriptor designs), so they stand in with Times New Roman, Menlo, and Arial Rounded MT Bold.
