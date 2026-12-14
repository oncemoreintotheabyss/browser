# The engines are a list in `EngineRegistry`, an app-side value, and every window gets the whole list

The first entry is the default for a new tab.
Adding an engine is adding its package to the project and one line to the list; `BrowserUI` shows the per-tab engine choice by itself once the list has two entries.
`EngineRegistry` imports `EngineInterface` for `any Engine`; the project does not list that package itself, it arrives through `BrowserUI` and `WebKitEngine`.
