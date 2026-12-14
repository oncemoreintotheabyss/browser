# Pause stops tasks but cannot block script

While paused, `runNextTask()` only checks the goal; when it is met, the continuation runs as the rest of the paused task, then the checkpoint that ends a task.
Timeouts still complete (that waiting is in parallel), but their tasks wait.
A host function such as `alert()` that must block script in mid-call cannot be expressed in a loop that does not own a thread; the engine has to block (or refuse) itself.
Step 3's "update the rendering or user interface if necessary" calls the paint hook for every fully active document; recording the pause duration is not modelled.
