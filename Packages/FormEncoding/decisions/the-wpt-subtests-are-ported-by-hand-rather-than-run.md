# The WPT subtests are ported by hand rather than run in JavaScript: there is no binding yet

A port writes the arguments as WebIDL would convert them (`1` and `null` become `"1"` and `"null"`; `undefined` for an optional value becomes `nil`), so subtests whose point is the list survive and those whose point is the binding (prototypes, records, iterators, `TypeError`s) are left out.
Upstream totals are written in each port, counted at the pinned commit; moving the pin means recounting them.
