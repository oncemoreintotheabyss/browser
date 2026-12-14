# An option's selectedness is worked out from attributes when needed

Without scripts or user input, the selectedness setting algorithm run at each insertion settles on the last option with a `selected` attribute, or else the first enabled option when the display size is 1.
It is computed only after a `selectedcontent` has been created in the parse, so ordinary pages pay nothing.
Rejected: storing selectedness and dirtiness per option, which is state for the form controls to own when they exist.
