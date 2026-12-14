# String objects make their index properties up front

StringCreate defines each code unit as a non-writable, enumerable, non-configurable property and `length` beside it, instead of a String exotic kind in the heap whose [[GetOwnProperty]] computes them.
Every observable answer is the same; the cost is a property per code unit, paid only by `new String` and ToObject of a string, never by a method call on a primitive.
Revisit if profiles show long String objects.
