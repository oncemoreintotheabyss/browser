# A change log the owner drains

Chosen: every mutation appends a `DOMChange` to a list in the tree while recording is on, and the owner takes the list with `takeChanges()` whenever it wants.
Records are plain data: insertion with the parent and the new siblings, removal with the old parent and old siblings, an attribute set (old value nil when added) or removed with its local name, namespace, and old value, and a character data change with the old value.
There is one record per node: moving a node is a removal then an insertion, and inserting a fragment moves each child.
Recording happens in the few primitives every mutation goes through (`link`, `unlink`, the three attribute list changes, the character data change), so no public method can forget it.
Copies made by `clone` record their own assembly, which nobody can be watching; that is harmless and keeps the primitives simple.

Recording is off until `startRecordingChanges()`, and then each mutation tests one flag.
Measured on the benchmark's build (interleaved runs, `script/benchmark 1000000 public [recording]`, nanoseconds per node): off 75.1 to 75.3 against 74.7 to 74.9 before the log existed, so within noise; on 96.5 to 97.2, because every node then appends a record and every element an attribute record holding its strings.

Rejected: callbacks (they would make `DOMTree` hold closures, losing `Sendable` and value semantics); a ring buffer that always records (it costs on every mutation whether anyone reads it or not, and a full ring loses records, so a consumer would need a way to know it missed some); a log per consumer (the owner fans out instead, which keeps the tree's state small).

What the standard's mutation records will need from this (DOM, "Mutation observers"):

- A `childList` record lists all nodes added and removed by one operation, with the previous and next sibling of the whole batch.
  Per-node records do not say where an operation starts and ends; the bindings will need either an operation marker in the log or to build records inside the method that performs the operation.
- Inserting a fragment queues one record for the fragment's removed children (with the suppress observers flag, so only when observed) and one for the insertion; replacing all children queues one record.
  Here those are sequences of per-node records.
- An attribute record names the attribute's local name and namespace and carries the old value only when an observer asked for it; this log always carries it.
- `characterData` records carry the old value, as here.
  Observers on ancestors with `subtree` are matched by walking up from the target at the time of the mutation, which the log cannot do later; that is another reason the bindings may build records at the call rather than from the drained log.
- Transient registered observers on removed nodes, and the "suppress observers" flag the parser and `replaceAll` use, have no equivalent here yet.
