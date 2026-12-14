# Bookmarks are one table of items, folders having no URL, ordered within a folder by a dense `position` that is rewritten for the folder's items on every insert or move

Bookmark collections are small (hundreds to a few thousand), so rewriting a folder's positions is cheap and keeps the order exact.
Deleting a folder deletes what is in it (`ON DELETE CASCADE`).
Moving a folder into itself or a folder inside it throws `BrowserDataError.folderMovedIntoItself`.
Rejected: fractional positions (exactness drifts) and a linked list (every read becomes a walk).
