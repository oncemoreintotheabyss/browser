# Spinning takes a continuation

A Swift closure cannot be stopped halfway and resumed later, so the steps after "spin the event loop" are passed as a continuation and the caller returns at once (that is step 7, "stop task").
The saved JavaScript execution context stack is the loop's script depth: it is emptied for the checkpoint of step 5, put back when the caller returns (the caller unwinds through whatever pushed it), and put back again around the continuation.
Goals are checked at the start of each `runNextTask()`.
Spinning outside any task uses the DOM manipulation task source.
