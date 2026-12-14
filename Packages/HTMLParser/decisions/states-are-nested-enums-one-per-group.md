# States are nested enums, one per group

`State` has one case per group and each group is an enum of its states, as in `.text(.rcdata)`.
Rejected: one flat enum of all 84 states with a single `switch`, which the cyclomatic complexity lint (10) does not allow and which would put every state in one file; and a table of closures indexed by state, which is slower to dispatch and easy to get out of order.
