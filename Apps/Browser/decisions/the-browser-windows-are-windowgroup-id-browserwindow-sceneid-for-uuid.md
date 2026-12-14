# The browser windows are `WindowGroup(id: BrowserWindow.sceneID, for: UUID.self)`, each presenting its own identity through `BrowserWindow(model:windowID:)`, so a page opened from the Bookmarks or History window brings its browser window forward (issue 355; see `Packages/BrowserUI/AGENT.md`)

SwiftUI's restoration of the group stays off on macOS, so the values are never restored; the app's own session restore is unchanged.
