# The engine choice appears only when the window was given more than one engine (`offersEngineChoice`): the engine's name on each tab, a menu on the New Tab button with one item per engine, and `EnginePicker` in the navigation bar

With one engine none of it is shown.
In the macOS tabs drawer a WebKit tab shows a symbol, two stacked layers, in place of the name: at the end of the row, or in a thumbnail's bottom trailing corner (issue 1510).
Rejected: the `safari` symbol, which may be reserved for referring to Safari, and a globe, which stands in for a site icon on a page with no domain.
The New Tab menu is iOS only: on macOS the address capsule's new tab button is plain and opens a tab on the default engine (issue 1507), which replaced keeping the menu there (#1373, judgment call 5).
The second engine that proves this is `HelloEngine` in the tests; the app has only WebKit.
