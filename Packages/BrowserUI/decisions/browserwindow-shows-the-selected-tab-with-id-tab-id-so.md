# `BrowserWindow` shows the selected tab with `.id(tab.id)`, so each tab is a distinct view: focus and text selection do not leak from one tab to the next

A tab that is not selected has no view; its page lives on in its view model and is given a fresh content view when the tab is selected again.
