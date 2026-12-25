# Tabs are reordered in the tabs drawer with SwiftUI's own reordering (`reorderable()` and `reorderContainer`), new in macOS 27

The system lifts the tab, shows where it would land, and reports the move; `BrowserWindowViewModel.moveTab(id:before:)` makes it.
It works in the drawer's `VStack`, in every layout, and the new order is saved with the session.
The drag only moves a tab within its own window; dragging one out, or into another window, is #2686.
Rejected: a drag gesture of our own, which would have to redo the placeholder and scrolling, and a `List` with `onMove`, whose row heights, insets, and selection would replace the layouts' own.
The bar of tabs on iOS and iPadOS does not reorder yet.
