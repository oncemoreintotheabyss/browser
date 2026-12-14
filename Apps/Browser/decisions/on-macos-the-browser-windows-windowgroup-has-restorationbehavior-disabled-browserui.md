# On macOS the browser windows' `WindowGroup` has `restorationBehavior(.disabled)`: `BrowserUI` restores the last session from the store, and the system reopening windows as well would make extra windows

(`.disabled` is not available on iOS, hence the `#if`.)
The group has the identifier `BrowserWindow.sceneID` so a window can open the others a restored session needs.
