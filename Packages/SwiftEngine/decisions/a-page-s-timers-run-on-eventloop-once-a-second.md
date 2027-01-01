# A page's timers run on EventLoop, once a second while its tab is not showing

`setTimeout()` and `setInterval()` are `PageTimers`, over EventLoop's `MainActorHost`: one loop for each document that has scripts.
A timer set while the document is parsed waits until the document is shown, because the tree belongs to the parser until then.
Each timer that fires is a task of `LiveDocument.run(_:)`, so what it changes is shown at the rate of every other change, and the loop runs one task at a time, so the reader's input gets in between two.
The loop gives nested timers the 4 ms that HTML does, and there is no other limit on how often a page may ask.
In a tab that is not showing, timers fire together, about once a second, as they do in other browsers: a page must not wake the processor for what nobody sees, but a page that keeps time or a session alive still works.
Rejected: stopping them there, which would leave a page stale when the reader comes back.
Rejected: slowing them further the longer a tab is hidden, as some browsers do, until a page is seen to need it.
Whether a tab is showing is whether its content view is on screen (`SwiftPage.visibleViewCount`), so a covered or minimized window's selected tab still counts as showing.
A document's timers stop for good when the page shows another document or is closed; until they do, their handlers and the document hold each other.
