# Processing instructions have no attribute map yet

The standard recently gave `ProcessingInstruction` an attribute map parsed from its data (pseudo-attributes such as `href` in `<?xml-stylesheet?>`).
Not implemented: nothing in the engine reads it yet, and it can be computed from the data when something does.
Processing instruction targets live in a dictionary keyed by node rather than a storage column, because the nodes are rare.
