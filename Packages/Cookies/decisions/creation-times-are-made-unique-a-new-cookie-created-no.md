# Creation-times are made unique: a new cookie created no later than the latest one the store has seen gets that time plus a microsecond, as Chrome's cookie store does

The retrieval order (5.8.3 step 4) sorts by creation-time, and a response that sets several cookies sets them in one instant (always, under a test clock); without this their order would be arbitrary.
A replaced cookie keeps its old creation-time (5.7 step 23).
