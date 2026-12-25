# A page's sound and video are held with one settable property, Page.isMediaSuspended

The app sets it for a page that must not be heard, such as a flagged page behind its cover, and the page keeps it across navigations, so it can be set before the page to be silenced loads.
What was playing plays on when it is lifted; what a page tried to start meanwhile stays paused, so lifting it does not set off a page's own autoplay.
Rejected: muting, which leaves a video running unseen, and which WebKit's `WebPage` does not offer; and a one-time pause command, after which the page could start again.
