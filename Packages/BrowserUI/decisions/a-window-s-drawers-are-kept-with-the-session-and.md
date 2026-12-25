# A window's drawers are kept with the session, and a new window starts with them as they were last changed in any window (`DrawerSettings.lastUsed`)

What is kept is which drawers are open, whether they are flipped, and the tabs layout (`WindowDrawers.saved`).
Changing one window's drawers does not change the other open windows.
Restoring a window is not a change, so it does not decide how the next new window starts.
The last change is saved with the settings at once, not after the session's delay, and is kept when the session is not restored.
Rejected: starting a new window like the one in front, which needs a window to be open.
