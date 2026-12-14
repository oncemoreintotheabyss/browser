# Session restore: `BrowserModel` reads the settings and the saved session once (`load()`), then each `BrowserWindow`, as it appears, asks it for a window (`openWindow()`): the next saved window not yet restored, or one tab at the home page

The first window also learns how many saved windows are left (`takeWindowsToOpen()`, nonzero once) and opens that many with `openWindow(id: BrowserWindow.sceneID)`, so several windows come back as several windows.
A tab whose engine is not in the list comes back with the first engine.
Where windows cannot be opened (`supportsMultipleWindows` false, an iPhone), only the first saved window opens; the others stay in the saved session.
A home page given at launch (`homeURLOverride`, the app's `-HomeURL`) skips the restore, so scripted checks start where they ask to.
