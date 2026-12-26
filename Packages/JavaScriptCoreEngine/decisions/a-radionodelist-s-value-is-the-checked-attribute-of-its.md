# A RadioNodeList's value is the checked attribute of its radio buttons

`RadioNodeList`'s `value` reads the first radio button with a `checked` attribute, and setting it gives the chosen one the attribute and takes it from the list's other radio buttons.
HTML has it read and set checkedness, which is a control's state apart from the attribute, but no control keeps a checkedness of its own yet (#3369): the entry list and activation read the attribute too.
Rejected: leaving the setter out, since `form.choice.value = "x"` would then throw in strict mode on pages that do it.
Rejected: keeping a checkedness in `RadioNodeList.js` alone, since the entry list would not see it.
When the controls get their own state, this reads and sets it instead.
