# Scripts run through a synchronous handler, called from the parse loop

`parseDocument(_:isScriptingEnabled:scripts:)` calls its `ScriptElementHandling` after the `runScript` event, with the tree `inout`, and only then pulls the next event.
The handler is synchronous: the parser is not incremental and cannot wait, so a handler that needs an external script fetches it before the parse (a preload pass over a first parse of the same text is enough) and runs it from memory at the pause.
Rejected: an `async` handler, which would make the parse loop `async` with the tree held across suspensions for a gain that only incremental input can use; and keeping `runScript` inside `TreeEventApplier`, which would make the applier generic over the handler.
The applier records each `script` element's start tag line, so error messages can point into the document.
