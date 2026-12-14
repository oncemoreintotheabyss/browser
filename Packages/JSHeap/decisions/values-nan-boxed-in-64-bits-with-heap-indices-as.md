# Values: NaN-boxed in 64 bits, with heap indices as payloads

| Candidate | Size | Stride | Build | Move | Sum numbers | Count objects | Compare |
|---|---:|---:|---:|---:|---:|---:|---:|
| NaN-boxed 64 bits, index payload | 8 | 8 | 6.9 | 3.4 | 1.0 | 1.7 | 3.3 |
| enum, class payloads | 9 | 16 | 5.8 | 19.8 | 1.0 | 1.7 | 5.2 |
| enum, index payloads | 9 | 16 | 5.5 | 6.0 | 1.0 | 1.7 | 5.1 |
| tagged 64 bits, int32 inline, boxed doubles | 8 | 8 | 8.4 | 3.1 | 4.4 | 1.7 | 6.0 |

Chosen: `JSValue` is a struct holding one `UInt64`.
A Number is stored as its own bits, with every NaN canonicalized to a single positive quiet NaN.
Every other value lives in the negative quiet NaN space: the top 13 bits set, a 3-bit tag (undefined, null, boolean, string, symbol, object, BigInt, and an internal "empty" for holes and uninitialized slots), and a payload, which for a cell is its 32-bit row index.
The value is trivially copyable, so moving it is a 64-bit copy with no reference counting.

Rejected:

- An enum with class payloads, the idiomatic Swift design. 16 bytes per value, and copying a value that holds an object is a retain plus a release of what it overwrote: 5.8 times slower than NaN-boxing to move values between registers, which is most of what an interpreter does.
- An enum with index payloads.
  No reference counting, but the tag does not fit beside a double: 16 bytes per value, so twice the memory traffic for registers and slots.
- A tagged word with Int32 inline and every other double boxed in the heap.
  Reading a Number is 4.4 times slower, and every fractional result of arithmetic would be an allocation and later garbage.

Int32 is not a separate representation for now: every Number is a double, as the spec says.
An Int32 fast path is an interpreter optimization that can be added inside the NaN space later.
