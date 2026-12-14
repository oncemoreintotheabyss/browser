# Scopes follow the specification's environments, not one per function

A named function expression's name, a class's inner name, a `catch` parameter, a `for` head, and the body of a function with parameter expressions each get their own scope, because each can hold a binding that shadows or is shadowed differently (`function f(a = x) { var x }` reads the outer `x`).
Blocks always get a scope, even an empty one, so the mapping from node to scope needs no rules.
