# Page zoom (issue 509) is remembered per host (`ZoomStore`, a `zoom_levels` table added by a new migration), like site icons; saving a zoom of 1 deletes the row, so only sites someone zoomed are kept

`IconKey` became `SiteKey`, the key both use.
