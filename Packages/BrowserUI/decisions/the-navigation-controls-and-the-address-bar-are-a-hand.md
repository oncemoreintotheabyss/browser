# The navigation controls and the address bar are a hand-built `NavigationBar` in the top safe area (`safeAreaBar(edge: .top)`), no longer items in the window toolbar

This reverses the earlier toolbar decision below.
Checked in the running macOS app: a `TextField` inside a `ToolbarItem` never takes part in `@FocusState`.
Setting the state to `true` did not focus it, and focusing it by hand never set the state, whether the state lived in the address bar or in the view that owns the toolbar.
So Command-L could not work there, and the "discard typed text when the field loses focus" behavior had never worked either.
In the safe-area bar both work.
Rejected: `searchable` with `searchFocused` as the address bar (a search field brings its own clear, cancel, and presentation behavior that an address bar does not want), and keeping only the buttons in the toolbar (two rows of chrome for one row of controls).
