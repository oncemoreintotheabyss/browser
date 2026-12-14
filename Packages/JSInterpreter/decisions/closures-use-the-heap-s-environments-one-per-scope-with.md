# Closures use the heap's environments, one per scope with captured bindings

Each environment is an object row with a parent link and slots, kept in a register while its scope runs; JSBytecode decides which scopes get one.
Measured with the closure benchmark: 605 ns to make a closure over a parameter and call it once, of which the environment is one allocation; the function object and its properties cost more.
