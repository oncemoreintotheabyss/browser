# Built-ins no script can reach are not checked

The built-ins coverage check asks a fresh realm from script whether each built-in is there, so it cannot see %ForInIteratorPrototype% or %AsyncFromSyncIteratorPrototype%: no script can reach either object.
The two differ inside the interpreter.
%AsyncFromSyncIteratorPrototype% is built, a realm intrinsic with `next`, `return`, and `throw` (`Builtins/AsyncFromSyncIterator.swift`), as V8, JavaScriptCore, SpiderMonkey, and Ladybird build it.
%ForInIteratorPrototype% is not built: for-in enumerates without an iterator object, and none of those four engines builds one either.
Their methods are listed in the gap lists against this decision rather than left out of the check, so the exception stays visible and a new one still fails.
Asking the realm's Swift intrinsics table instead was rejected: it would need a second, hand-kept map from the specification's intrinsic names to `Intrinsic` cases, and the interpreter runs for-in without a %ForInIteratorPrototype% at all, which nothing a script can do observes.
