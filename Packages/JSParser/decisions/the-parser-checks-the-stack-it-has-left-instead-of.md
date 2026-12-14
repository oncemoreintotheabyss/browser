# The parser checks the stack it has left instead of counting nesting levels

`checkStackDepth()` compares the address of a local with the thread's stack bounds (`pthread_get_stackaddr_np`) wherever the grammar recurses, and throws a `JSSyntaxError` with `isResourceLimit`.
Rejected: a fixed maximum depth (a debug build on a 512 KB secondary thread overflows at about twenty levels, while the main thread could take hundreds; no one number fits).
The test262 run uses its own threads with large stacks for the same reason.
