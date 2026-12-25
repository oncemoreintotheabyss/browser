# A page action is on when what it made exists, and only Flag and Reader Mode have a state of their own (`PageActionLibrary`)

Bookmark, Like, and Read Later are on when the page has a bookmark of that type, so deleting it anywhere turns the action off.
Archive Offline works the same way once it is built; until then it only switches, per window.
Flag and Reader Mode make nothing to look for, so which pages have them on is kept in the store: Reader Mode by exact address, Flag by the address without its `#fragment`.
All of it is read at launch, so that whether a page is flagged is known before any of it shows.
Rejected: one stored state for every action, which would say a page is bookmarked after its bookmark was deleted.
