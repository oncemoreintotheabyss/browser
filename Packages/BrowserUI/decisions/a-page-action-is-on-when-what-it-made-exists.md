# A page action is on when what it made exists, and only Flag and Reader Mode have a state of their own (`PageActionLibrary`)

Bookmark is on when the page has a bookmark, and Like when it has a like, so deleting either anywhere turns it off.
Read Later and Archive Offline work the same way once they are built; until then each only switches, per window.
Flag and Reader Mode make nothing to look for, so which pages have them on is kept in the store, by exact address.
All of it is read at launch, so that whether a page is flagged is known before any of it shows.
Rejected: one stored state for every action, which would say a page is bookmarked after its bookmark was deleted.
