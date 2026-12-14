# About Browser opens `AboutWindow`, a SwiftUI `Window` scene, in place of the system's About panel (`CommandGroup(replacing: .appInfo)`, macOS only)

The system panel is not a SwiftUI scene, so while it was in front the focused scene value stayed the browser window behind it, Close Tab stayed in the menu, and Command-W closed a tab (issue 288).
A SwiftUI window clears the focused value, as the Settings window already does, so the system's Close answers Command-W there.
The window shows the app's symbol, name, and version (`AboutInfo`, from the bundle), is not restored at launch, and is left out of the Window menu (`commandsRemoved()`).
