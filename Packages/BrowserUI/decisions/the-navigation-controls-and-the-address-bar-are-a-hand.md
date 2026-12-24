# The navigation controls and the address bar are a hand-built `NavigationBar` in the top safe area (`safeAreaBar(edge: .top)`), no longer items in the window toolbar

This is iOS and iPadOS now: on macOS the same controls are the `AddressCapsule`, floating over the page.
Checked in the running macOS app: a `TextField` inside a `ToolbarItem` never takes part in `@FocusState`.
Setting the state to `true` did not focus it, and focusing it by hand never set the state, whether the state lived in the address bar or in the view that owns the toolbar.
Owning the state outside the item and deferring the change did not help either.
So Command-L could not work there, and the "discard typed text when the field loses focus" behavior had never worked either.
In the safe-area bar both work.
Rejected: the window toolbar's own placements (`.navigation`, `.principal`, `.primaryAction`), which let each platform lay the controls out its own way, but on macOS also pushed every item into the overflow menu when the address bar had no maximum width.
Rejected: `searchable` with `searchFocused` as the address bar (a search field brings its own clear, cancel, and presentation behavior that an address bar does not want), and keeping only the buttons in the toolbar (two rows of chrome for one row of controls).
