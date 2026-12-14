# The `selectedcontent` tests stay on the expected-failure lists

Four tests in `webkit02.dat` expect the text of the selected `option` to appear inside `<selectedcontent>`.
That copy is made by the DOM when the parser finishes an `option` (its "children parsed" steps), not by tree construction, so it is the consumer's to do on `closeElement`.
Rejected: teaching the test recorder to clone, which would make the tests pass without the parser doing anything.
