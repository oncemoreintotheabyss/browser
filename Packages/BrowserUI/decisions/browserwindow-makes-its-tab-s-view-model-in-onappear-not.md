# `BrowserWindow` makes its tab's view model in `onAppear`, not in `init` or as a `@State` default

SwiftUI may build the view's value many times, and each view model makes an engine page.
Rejected: `@State private var tab = BrowserTabViewModel(...)`.
