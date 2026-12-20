# The address capsule keeps clear of both drawer toggles, and the page is never narrower than the narrowest capsule

Issue 1518: in a narrow window the right drawer's toggle was drawn over the address capsule.
`WindowDrawers` insets the capsule past a closed drawer's toggle on both sides, and gives the page a minimum width (`minimumPageWidth`): the narrowest capsule (`AddressCapsule.minimumWidth`) between those insets.
The page's minimum width becomes the window's, so on macOS the window cannot be made narrower than the drawers plus that, which is more than the app's 200-point minimum.
Rejected: letting the capsule drop buttons or squeeze the address field below 120 points to fit any width, since a field that narrow shows almost nothing of the address.
Rejected: letting the capsule pass under the toggle, which is the bug.
