# Likes and pages to read later are bookmarks of another `BookmarkType`, outside the folders

They are rows in the same table, so an icon, a title and a deletion work alike for all three (the owner's choice, #1514 and #1515).
A page can have one of each type as separate items, so unliking a page leaves its bookmark alone.
Liking a page twice keeps the first like and its date; plain bookmarks can still repeat, one per folder.
Only plain bookmarks go in folders and have an order; the others are read newest first, and moving one throws `BrowserDataError.notKeptInFolders`.
`bookmarkTree()` and `bookmarks(matching:limit:)` return only plain bookmarks, so likes are neither in the Bookmarks window nor suggested by the address bar as bookmarks.
Every item records when it was added; those from before that have no date, and sort last.
Rejected: one item with a set of types (it would need a date for each, and a folder only for one), and a case of `BookmarkItem.Kind` for each type (every reader of a bookmark's URL would have to list them all).
