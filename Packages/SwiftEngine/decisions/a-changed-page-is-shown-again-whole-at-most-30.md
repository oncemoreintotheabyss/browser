# A changed page is shown again whole, at most 30 times a second

A script that runs once the page is shown changes the tree its `DocumentHost` holds (`LiveDocument`), and the end of each task compares that tree's `mutationCount` with the shown copy's (`SwiftPage+Changes`).
When it moved, the document is styled, laid out, and painted again off the main actor, one at a time, and every change made meanwhile goes into the next.
Two showings begin at least 33 ms apart, so a page that changes at every task leaves the main actor to the reader between them.
Rejected: 60 times a second, since laying out a page of any size takes longer than a frame and would leave other work no processor to run on.
Rejected: showing a change inside the task that made it, which would lay out the page on the main actor for each of many changes.
What the document fetched is kept for its life (`KeptSubresources`), so a change fetches only what is new, and an image that failed is not tried again.
Its stylesheets' text is kept but parsed again each time.
Restyling and laying out only what changed is later work, in Style and Layout.
