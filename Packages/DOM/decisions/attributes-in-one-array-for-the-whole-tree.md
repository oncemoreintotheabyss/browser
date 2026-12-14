# Attributes in one array for the whole tree

Chosen: every attribute of every element is an `Attribute` in one array the tree owns, `attributeSlots`; an element's record holds where its attributes start and how many there are (two `UInt32`s where the list used to be, so the record is no bigger).
An element's attributes are contiguous and in order.
Adding one to an element whose range is not at the end of the array first moves the range to the end and empties the old slots; removing one moves the rest of the range up.
When more than half the array (and more than 1,024 slots) is unused, it is compacted in one pass over the element records, only between operations, never while a range is moving.
Freeing an element empties its slots.
Copies append the original's attributes one by one (by index: a slice of the array held across an append would copy the whole array, which is also why moving a range appends slot by slot).

Why: each element with attributes used to make one heap allocation for its list, which building and tearing down paid for.
A parser adds an element's attributes right after creating it, so its range is at the end of the array and nothing ever moves while a page is built.

Measured first as two candidates in `script/benchmark` (`script/benchmark 1000000 attributes`): a row arena with string names and either a list per element or one array, otherwise identical.
Quiet runs, nanoseconds per node: build 47.3 to 50.0 against 43.6 to 46.8, teardown 22.7 to 23.3 against 8.6 to 8.9, the reads the same.
Then `DOMTree` itself, interleaved runs of `script/benchmark 1000000 public` before and after:

| `DOMTree` through its public API | Build | Match name | Match class | Walk to root | Rotate | Teardown |
|----------------------------------|------:|-----------:|------------:|-------------:|-------:|---------:|
| a list per element               |  84.8 |       14.7 |        33.1 |         16.2 |   17.0 |     22.7 |
| one array for the tree           |  72.0 |       14.9 |        33.5 |         15.4 |   17.2 |      8.8 |

Cost: `attributes(of:)` now copies the element's attributes into a new array instead of handing out the stored one; it is used for serialization, not on the matching paths, which read the slots in place.
Changing an attribute of an element whose range is not at the end moves its attributes, which a script setting attributes on old elements pays for; the compaction bounds the waste at half the array.

Rejected: a list per element (the old design, slower above); a fixed number of inline attributes per record (it grows every element, most of which have one or two attributes, and still needs a fallback).
