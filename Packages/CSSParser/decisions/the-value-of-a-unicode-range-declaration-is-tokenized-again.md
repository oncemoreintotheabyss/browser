# The value of a `unicode-range` declaration is tokenized again from the value's own text

The specification re-tokenizes the text of everything "consume a list of component values" returned, which still includes the `!important`, so read literally the `!important` would end up back in the value.
We re-tokenize only the value, after the important flag is taken out.
