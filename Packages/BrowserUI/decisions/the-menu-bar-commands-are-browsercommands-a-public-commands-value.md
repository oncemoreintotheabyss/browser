# The menu bar commands are `BrowserCommands`, a public `Commands` value the app adds to its scene

It finds the focused window with `@FocusedValue(BrowserWindowViewModel.self)`, which `BrowserWindow` publishes with `focusedSceneValue`.
Open Location goes after New Window in the File menu, Reload Page and Stop go at the top of the View menu, Back and Forward in a History menu, as in Safari.
The keyboard shortcuts live on the commands only, not also on the buttons, so nothing is bound twice.
Stop is Command-Period.
