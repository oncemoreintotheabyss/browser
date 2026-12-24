# The macOS window is the UI Lab sketch's Drawers window (issues 1373 and 1059; the judgment calls are listed in 1373): the page under a clear title bar, an address capsule (`AddressCapsule`) floating over its bottom-left, and `DrawerColumns`: tabs drawer | page | actions drawer, as an `HStack` so the page narrows rather than being covered

Drawer state is `WindowDrawers`, per window and not saved.
The toolbar is empty, so the capsule's text field is an ordinary view and takes focus.
Rejected: the sketch's earlier title bar with a button per tab (#1059 replaced it; its title bar holds only the window buttons), the inspector (floats over the content on macOS 27), and revealing drawers on hover. iOS and iPadOS keep `TabBar` and `NavigationBar`.
Rejected: the layout before it (issue 792), with the buttons in the window's toolbar and the address bar in a row of its own above the tabs.
