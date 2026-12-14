# Tabs are this package's own (`BrowserWindowViewModel` holding `BrowserTabViewModel`s, drawn by `TabBar`), not macOS window tabs and not `TabView`

Each tab must own a `Page` and an engine, the same tabs must work on iOS, and the tab bar has to be testable through a view model.
The tab bar sits above the navigation bar: the address bar and the engine picker belong to the tab, so they are below it.
