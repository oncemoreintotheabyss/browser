# Site icons (issue 364) are kept one per host (`IconStore`, an `icons` table added by a new migration), as the image file's bytes, replaced whole when a newer one is saved

Per host, not per page: every page of a site shows the same icon in history and bookmarks, and a page never visited (a bookmark) still finds its site's.
The host is lowercased; an address without one (`file:`) has no icon.
The bytes are not decoded or resized here: this package knows nothing of images, and the UI decodes them at the size it shows.
Rejected: per-page icons (one row per history page for the same bytes) and keeping the icon's own URL (nothing needs it yet).
(Icons are now deleted when history is cleared, see above.)
