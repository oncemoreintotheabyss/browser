# The engine finishes the checkpoint

Steps 4 to 6 of "perform a microtask checkpoint" (notify about rejected promises, ClearKeptObjects) belong to the engine and bindings, so `ScriptEngine` has `finishMicrotaskCheckpoint(context:)`, with an empty default.
It runs while the checkpoint flag is still set, as the standard orders it.
