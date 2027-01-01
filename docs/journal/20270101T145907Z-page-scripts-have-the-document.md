# Page scripts have the document

Until today a page's scripts in the Swift engine could print to the console and nothing else.
Now they have `document`: they find elements, make new ones, change text and classes, set styles, and read computed style, and the page is shown as they left it.

Most of this was already built and tested, in JavaScriptCoreEngine's bindings and the web-platform-tests pages that run on them.
What was missing was the page handing its tree over.
The engine already parsed a page with scripts twice, once to find what to fetch and once to run the scripts where they stand, and that second parse now lends its tree to each script as it runs.
Since it all happens before the page is first shown, nothing has to be laid out again.

It also means nothing happens afterwards.
There are no timers, no loading events, and no clicks yet, so a menu does not open and a page that builds itself on `DOMContentLoaded` stays empty.
Drawing the page again when a script changes it comes next, then timers and the loading events.
