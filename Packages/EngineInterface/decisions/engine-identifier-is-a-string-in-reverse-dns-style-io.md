# `Engine.identifier` is a `String` in reverse-DNS style (`io.github.oncemoreintotheabyss.WebKitEngine`), named `identifier`, not `id`

Saved sessions store it, so it must outlive renames of the display `name` and of the Swift type.
Rejected: `Identifiable` (an `any Engine` existential still does not conform, so `ForEach` gains nothing, and `id` reads as a per-instance identity rather than a per-engine one), a UUID (unreadable in a stored session and easy to paste wrong), and an enum of known engines (the contract cannot list engines that do not exist yet).
Two values of the same engine type share an identifier, so it identifies the engine, not the value.
