# Collector: stop-the-world, non-moving mark-sweep, with a write-barrier funnel

Chosen for version one: a full, non-moving mark-sweep collection at a safepoint.
Marking uses an explicit stack, never recursion, so deep graphs cannot overflow the native stack.
Sweeping puts dead rows on per-kind free lists.
A collection is due when the cells allocated since the last one exceed the larger of a minimum and the number that survived it, so the heap may grow to about twice its live size.

What is true now so a generational or incremental collector is possible later:

- Every store of a reference into a cell goes through one internal function.
  Its barrier is empty today; a generational collector adds its remembered set there, an incremental one its marking barrier, without touching any caller.
- Roots are precise, and every reference lives in a heap array the collector can enumerate (slots, elements, the root stack, persistent roots).
  No reference hides on the native stack across a safepoint.
  So a moving collector can later update every reference, which is what compaction and a copying nursery need.

Rejected for now: a moving or generational collector.
Either needs the barrier and the precise roots above, which are in place, plus forwarding and a remembered set, which are not worth their complexity before there is an interpreter to measure.
