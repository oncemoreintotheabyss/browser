# A checkpoint inside a task gives the task back

"Perform a microtask checkpoint" sets the currently running task to each microtask and then back to null.
A checkpoint also runs inside a task, after each callback the task invokes, and the rest of the task is still running then: a timer task goes on to reschedule its interval, which reads the currently running task's timer nesting level.
So the loop restores the outer task after each microtask instead of setting null.
Otherwise an interval whose callback queued a microtask would lose its nesting level and escape the 4 ms clamp.
