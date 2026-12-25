# A text file is kept clear of the title bar by padding its document

WebKit shows a text file as a document of its own making, one `pre` in a `body`, which has the file's MIME type as its `contentType`; that tells it from a web page, which is never touched.
The top padding is `Page.topInset`, inside what scrolls, so the text starts below the window's buttons and still scrolls under them; the sides get 16 points.
It is set when the document takes over, so the text is not seen to move, and again when the load ends, the title bar changes, or the page is zoomed, since the root element's CSS `zoom` scales the padding too.
Rejected: scrolling the page down a little instead, which needs empty space above the text to scroll over, and so is the same padding with another step.
