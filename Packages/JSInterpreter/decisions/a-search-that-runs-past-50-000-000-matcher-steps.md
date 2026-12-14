# A search that runs past 50,000,000 matcher steps throws a RangeError

The specification says nothing about catastrophic backtracking; a RangeError (as for too-deep recursion) is catchable and names the cause, and the limit is far above what any test262 pattern needs.
Rejected: tying it to `stepLimit`, which counts loop iterations and calls, a different unit.
