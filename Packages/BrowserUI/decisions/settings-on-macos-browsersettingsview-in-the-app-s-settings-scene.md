# Settings: on macOS, `BrowserSettingsView` in the app's `Settings` scene, which brings Command-Comma; on iOS, a sheet from the menu at the end of the tab bar

Each change is saved at once through `BrowserModel.updateSettings(_:)`; the search provider reaches every open tab.
The home page is applied as soon as the typed text is an address (by `TypedAddress`'s rules), and empty text means windows start empty.
The choice of providers is `SearchProvider.builtIn`; a custom template is not offered yet.
