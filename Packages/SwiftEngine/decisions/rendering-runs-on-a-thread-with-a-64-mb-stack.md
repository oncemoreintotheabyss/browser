# Rendering runs on a thread with a 64 MB stack

(issue 752, `DeepStackThread`): style, layout, and paint recurse once per level of the document, and Swift concurrency's threads have about 512 KB, which en.wikipedia.org/wiki/Cat overflowed in a debug build.
Rejected: making layout iterative (every stage's recursion, in other packages), and a cap on nesting depth (a page past it would lay out wrong).
A thread per rendering costs tens of microseconds.
Hit testing, find, and selection still walk the fragment tree on the main actor, whose stack is 8 MB.
