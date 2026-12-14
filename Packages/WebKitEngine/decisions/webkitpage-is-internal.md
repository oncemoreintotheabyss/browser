# `WebKitPage` is internal

The app must not be able to reach the `WebPage`; if it could, engine-specific code would leak across the seam.
