# How the drawers were left (`SavedDrawers`) is kept twice: with each `SavedWindow`, for restoring that window, and in `DrawerSettings.lastUsed`, for a new window to start with

Windows can differ, so one shared state could not bring back each as it was.
Both are optional, so a session or settings saved before still load.
Rejected: starting a new window like the newest saved one, which is gone when the last session is not restored.
