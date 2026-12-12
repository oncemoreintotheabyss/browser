/// A handle naming one object cell of a `JSHeap`. It is the cell's row index;
/// it says nothing else, and is meaningful only with the heap that made it.
public struct JSObject: Hashable, Sendable, BitwiseCopyable {
  @usableFromInline let index: UInt32

  @usableFromInline init(index: UInt32) {
    self.index = index
  }
}

/// A handle naming one string cell of a `JSHeap`. Two handles to different
/// cells can hold the same code units; compare contents through the heap.
public struct JSString: Hashable, Sendable, BitwiseCopyable {
  @usableFromInline let index: UInt32

  @usableFromInline init(index: UInt32) {
    self.index = index
  }
}

/// A handle naming one BigInt cell of a `JSHeap`. BigInts are interned, so
/// handle identity is equality of value.
public struct JSBigInt: Hashable, Sendable, BitwiseCopyable {
  @usableFromInline let index: UInt32

  @usableFromInline init(index: UInt32) {
    self.index = index
  }
}

/// A handle naming one symbol cell of a `JSHeap`. Every symbol is its own
/// cell, so handle identity is symbol identity.
public struct JSSymbol: Hashable, Sendable, BitwiseCopyable {
  @usableFromInline let index: UInt32

  @usableFromInline init(index: UInt32) {
    self.index = index
  }
}
