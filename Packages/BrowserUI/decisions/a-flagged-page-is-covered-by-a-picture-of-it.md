# A flagged page is replaced by a cover (`PageCoverView`), a blurred picture of it with Show and Unflag, rather than blurred in place

Flag is for hiding a page from oneself later: only the person flags a page, and the page's title and address still show, so they know what they are deciding about.
While a page is covered, the engine's view is not in the window, so nothing of it can be clicked, typed into, or read by VoiceOver.
The one exception is before its picture is taken, when the view is behind the opaque cover, invisible and disabled: the Swift engine draws a page only once its view has a size.
Show lasts until the tab leaves the page (`uncoveredURL`), survives a reload, and is never saved; another tab on the same page stays covered.
The tab's thumbnail is covered too, and stays so after the tab leaves the page until the next page's snapshot replaces it (`snapshotURL`).
Settings can have the picture pixelated or leave a plain background instead (`FlaggedPageCover`); the window's cover and the thumbnails follow it at once.
The blur is a share of the picture's width, and a pixelated picture is 16 squares across at any size, so a thumbnail hides as much as the whole page's cover.
A flag is for the page at any place in it, so its address is kept without its `#fragment`, though a bookmark is for one exact address: showing a page someone asked not to see is the worse mistake.
The cost is on a site that puts which page it is after the `#`, where flagging one page flags them all.
Going to another place in a shown page is not leaving it, so it stays shown.
A covered page's sound and video are suspended (`Page.isMediaSuspended`), going by the engine's page rather than what the tab shows, since a flagged page is still there behind the error of a navigation that failed.
Web Audio can still be heard in WebKit (issue 3086).
Rejected: SwiftUI's `blur` on the live page, which leaves it there to be clicked and read aloud.
