# An arrow function may only start where an AssignmentExpression starts

`parseAssignment` records that offset, and the primary expression parser makes an arrow function only at it.
Nothing may be applied to an arrow function without parentheses, which each level above checks with one comparison.
