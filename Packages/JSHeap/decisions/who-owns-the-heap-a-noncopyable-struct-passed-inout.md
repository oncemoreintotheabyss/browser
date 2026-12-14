# Who owns the heap: a noncopyable struct passed `inout`

| Owner | Allocate, write, read |
|---|---:|
| final class, shared reference | 16.7 |
| noncopyable struct, passed inout | 6.0 |

Chosen: `JSHeap` is a `~Copyable` struct.
Built-ins and internal methods take it `inout`.
A class's stored properties are checked for exclusive access at run time on every mutation whenever the optimizer cannot see every reference to the object, which is always the case across a call to a built-in: 2.8 times slower here, and 4 times slower in the root benchmark before it was converted.
Noncopyable rather than an ordinary struct, because a copy of a heap would duplicate every array and fork the object graph, and the compiler should refuse that rather than allow it silently.

Consequence for the interpreter: keep the heap in a local or an `inout` parameter for the duration of the run loop, not behind a class's property accessed on every instruction.
