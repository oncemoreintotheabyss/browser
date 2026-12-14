# Back and forward load the neighboring `BackForwardList` item (`backList.last`, `forwardList.first`) with `WebPage.load(_:)`

`WebPage` has no `goBack()` or `goForward()` in the macOS 27.2 SDK.
`canGoBack` and `canGoForward` are whether those lists are empty.
