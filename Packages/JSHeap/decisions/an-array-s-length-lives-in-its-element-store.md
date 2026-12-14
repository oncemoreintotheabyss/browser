# An array's `length` lives in its element store

`length` is not a slot in the shape: the element store holds it and whether it is writable, and the storage layer reports it as a non-enumerable, non-configurable data property.
So an array's shape describes only its other named properties, and growing an array by an index never touches a shape.
The atom `"length"` is made with the first array and is a root from then on.
`makeArray` takes its prototype from the caller, because the intrinsics (%Array.prototype%) belong to the realm, which does not exist yet.
