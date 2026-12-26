# Page zoom (issue 509): View > Zoom In (Command-plus), Zoom Out (Command-minus), and Actual Size (Command-0) step the tab's page through `ZoomSteps` (50% to 300%) and save the level for the page's site in the store (`ZoomStore`), only when the tab records history

Each tab follows the host of its page's address and, when it changes, gives the page that site's remembered zoom, or 1.
Switching engines keeps the zoom.
Actual Size saves 1, which the store takes as forgetting the site.
While an article shows they change the size of articles instead (Reader mode's decision).
