# The parser's processing instruction entry point is labeled `uncheckedTarget:`

`createProcessingInstruction(target:data:in:)` already names the throwing, script-facing method, and the existing signatures cannot change.
The non-throwing one is `createProcessingInstruction(uncheckedTarget:data:in:)`.
Rejected: an unlabeled first argument, which reads as the same method.
