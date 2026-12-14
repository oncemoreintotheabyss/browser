# ArraySetLength's conversions are the interpreter's

When the heap answers `needsPrimitive` for an object assigned to an array's `length` (by [[Set]] or `Object.defineProperty`), `arrayLengthNumber` runs ToNumber twice (ToUint32's and ToNumber's ToPrimitive, as the specification observes) and the heap is asked again with the Number.
