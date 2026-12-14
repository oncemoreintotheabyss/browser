# ToNumber of an object is the interpreter's

`toNumber` covers every value but an object, and throws `needsPrimitive` for one.
ArraySetLength therefore throws `needsPrimitive` when given an object as the new length; the interpreter must perform ToUint32 and ToNumber itself (two observable ToPrimitive calls, in that order) and call again with the Number.
For primitives the two conversions are not observable, so one ToNumber serves both.
