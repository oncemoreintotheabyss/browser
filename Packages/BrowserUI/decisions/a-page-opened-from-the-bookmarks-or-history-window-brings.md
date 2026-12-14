# A page opened from the Bookmarks or History window brings its browser window forward (issue 355)

SwiftUI brings a window forward only by opening it with the value it presents, so each `BrowserWindowViewModel` has an `id`, and `BrowserWindow(model:windowID:)` takes the binding of a value-based `WindowGroup(id:for: UUID.self)` and sets it to that `id` when the window opens; `openInFrontmostBrowserWindow` then calls `openWindow(id:value:)`.
A window opened with no value (Command-N, a restored window) gets its value this way too.
`BrowserWindow(model:)` still works for a `WindowGroup` with no value; its windows just are not brought forward.
Rejected: closing the library window after each page (it would have to be reopened to choose a second page, and the browser window coming forward then is up to the system), and restoring sessions through SwiftUI's window values (the app restores its own session, and SwiftUI's restoration is off on macOS).
