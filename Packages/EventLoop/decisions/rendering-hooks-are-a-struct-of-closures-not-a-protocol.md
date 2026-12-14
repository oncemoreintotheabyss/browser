# Rendering hooks are a struct of closures, not a protocol

Each takes the document and the loop `inout`, so a step can fire events and invoke callbacks (each followed by its microtask checkpoint).
The loop copies the struct before calling into it, which a protocol existential with a noncopyable engine would make harder.
Every hook has a default (keep the document, do nothing), so a host supplies only what exists; the order is fixed by the loop.
