# There is no nesting depth limit yet

The specification allows one and browsers have one (512 in Blink).
Without it, twenty thousand nested `<div>` (100 KB) take about 1.2 s in a release build, because every block start tag searches the whole stack for a `p` in button scope.
Rejected for now: picking a limit before there is a consumer to agree it with.
