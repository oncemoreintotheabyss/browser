# One update-the-rendering task at a time, for every document

The standard queues a task per navigable with a rendering opportunity, each updating every document that currently has one; with two such tasks queued, the second would run animation frame callbacks the first one's callbacks requested, in the same frame.
The standard allows queuing the task only when one is not already queued, so the loop does that, and a later opportunity before it runs only moves the frame time on.
The task has no document, so it runs whichever documents are active.
