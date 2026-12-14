# The parser treats every well-formed construct as valid in the current context

The specification leaves validity to whoever knows the properties, selectors, and at-rules.
So the parser keeps unknown declarations and rules, and the Style and Selectors packages drop what they do not recognize.
The grouping of declarations and rules comes out the same either way.
