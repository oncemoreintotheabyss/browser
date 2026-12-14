# Closing the last tab closes the window: the view model reports `hasNoTabsLeft` and `BrowserWindow` calls `dismiss()`

Where the environment says windows cannot be closed (`supportsMultipleWindows` is false, as on an iPhone) the window gets a new empty tab instead of being left blank.
Rejected: the view model closing the window itself (it would need a SwiftUI environment action).
