# Option selectedness is kept in the bindings and caught up when read

An option's selectedness and dirtiness are HTML state the DOM package does not keep, so `Selectedness.js` keeps them by node handle, starting from the `selected` attribute the first time an option is looked at.
HTML runs steps when an option is inserted into or removed from a select, and when its `selected` attribute changes: an inserted selected option unselects the others, and the selectedness setting algorithm runs.
The bindings are not told of the parser's mutations or of attribute changes, so before a select's options are read, they compare its list of options and each option's attribute with what they saw last, and run those steps for what changed.
Rejected: computing selection from the attributes on every read, since `selectedIndex = -1` and an option's `selected` setter must leave a state the attributes cannot express.
Rejected: hooks in the DOM package's mutation paths, which would put HTML's form state into the DOM package for one consumer.
Several changes between two reads are caught up as one, in tree order rather than the order they happened.
