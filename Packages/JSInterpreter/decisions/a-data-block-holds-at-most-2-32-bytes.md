# A data block holds at most 2^32 bytes

CreateByteDataBlock throws a RangeError when a block cannot be made, and test262 asks for petabytes to see it; past 4 GiB (for `maxByteLength` too) this engine says so up front instead of letting the allocation fail.
A resizable buffer allocates only its current length.
