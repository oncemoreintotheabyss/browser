# A new content view starts where the page was scrolled

BrowserUI gives a tab a fresh content view each time it is selected (issue 1506), and the contract says each view of a page shows the same live content, so `PageContentView` seeds its `ScrollPosition` from `contentViewScrollOffset` in its initializer.

Rejected: keeping every tab's view alive, hidden, in BrowserUI. It would draw and lay out every background tab, and carry each tab's title, toolbar, and focus into the selected one's; the position is the engine's to keep.
