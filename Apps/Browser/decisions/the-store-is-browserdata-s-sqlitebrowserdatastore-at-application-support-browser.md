# The store is `BrowserData`'s `SQLiteBrowserDataStore` at `Application Support/Browser/<name>.sqlite`, where the name is `BrowserData` unless the `-DataStoreName` launch argument gives another (letters, digits, and hyphens only, so it cannot leave the folder)

A store that cannot be opened (for example, one written by a newer build) is left untouched, the failure is logged, and the app runs on an in-memory store rather than not starting.
The project lists `BrowserData` as a direct package dependency, because the app now names its types; before, it only arrived through `BrowserUI`.
