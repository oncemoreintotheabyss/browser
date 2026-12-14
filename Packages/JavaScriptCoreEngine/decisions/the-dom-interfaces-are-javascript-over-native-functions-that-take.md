# The DOM interfaces are JavaScript over native functions that take node handles

Each interface is a class in `Sources/JavaScriptCoreEngine/Bindings/`, one script per interface or mixin, run once per realm in the order `DOMBindings.scripts` lists (an interface after what it extends or includes).
The scripts call native functions (`DOMBindings+*.swift`) that never reach page scripts; nodes cross as integer handles, and the scripts keep one wrapper per handle, so a node is the same object every time.
Prototype chains, accessors, `instanceof`, and brand checks are then plain JavaScript, and a native function is a few lines over `DOMTree`.
Rejected: `JSExport` classes (a method with two arguments gets a mangled name without `JSExportAs`, which Swift lacks; properties become per-object, not prototype accessors), and a `JSClassRef` per interface through the C API (much more code for each member).
