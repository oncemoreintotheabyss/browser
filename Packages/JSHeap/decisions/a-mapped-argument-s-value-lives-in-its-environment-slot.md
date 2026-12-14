# A mapped argument's value lives in its environment slot

A mapped arguments object is a row of kind `mappedArguments` whose [[ParameterMap]] (an environment and a slot per mapped index) is in a side table.
A mapped index is an ordinary element whose stored value is ignored while it is mapped: reading it reads the slot, and replacing a data property writes both, so the element holds the last value when deleting, an accessor, or `writable: false` unmaps it.
That is observably the specification's map object, without one.
Rejected: having the interpreter intercept arguments objects (the reasons typed arrays are here apply, and the interpreter's prototype walks would miss them); and copying values between parameters and elements at each write (a parameter assignment would need to know about the object).
