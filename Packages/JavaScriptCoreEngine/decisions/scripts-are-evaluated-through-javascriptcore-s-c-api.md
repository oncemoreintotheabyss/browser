# Scripts are evaluated through JavaScriptCore's C API

`JSContext.evaluateScript(_:withSourceURL:)` has no starting line, so an inline script's errors would count lines from its own first line.
`JSEvaluateScript` takes one, so errors in inline scripts give lines of the document, as browsers do.
The exception comes back through its out parameter rather than `JSContext.exceptionHandler`, so each call's exception belongs to that call.
JavaScriptCore's own error objects carry `line`, `column` (the column of a call is its parenthesis), and `sourceURL`; a thrown value that is not an error gives its string only.
