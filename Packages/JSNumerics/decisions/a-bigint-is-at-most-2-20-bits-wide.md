# A BigInt is at most 2^20 bits wide

Multiplication, exponentiation, a left shift, and `asUintN` of a negative value return `nil` (the engine's RangeError) rather than make a wider value.
The specification lets an implementation throw when it cannot make a BigInt; the limit is far below what memory allows (V8's is 2^30) because arithmetic is schoolbook, quadratic in the width, and a debug build squaring two 2^19-bit values already takes seconds.
Raise it when Karatsuba multiplication is here.
Addition and subtraction grow one bit at a time and are not checked.
