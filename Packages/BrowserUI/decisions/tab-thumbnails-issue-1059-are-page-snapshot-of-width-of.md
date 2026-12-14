# Tab thumbnails (issue 1059) are `Page.snapshot(of:width:)` of the top 1024 by 1366 CSS pixels (a tablet in portrait, as the sketch took), 400 pixels wide, kept as the tab's `snapshot` and taken again each time the page finishes loading while a snapshot layout is shown

The landscape layouts crop the top of the same picture.
A page laid out narrower than 1024 (the Swift engine lays out at the window's width) leaves a clear strip at the right.
The drawers' Settings are `BrowserSettings.drawers`, read live from `BrowserModel.settings`; the Tabs and Actions tabs are macOS only, like the drawers.
