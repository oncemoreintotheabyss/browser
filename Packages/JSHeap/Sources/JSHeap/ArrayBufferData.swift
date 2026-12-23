/// An ArrayBuffer's or SharedArrayBuffer's data block and the facts about
/// it that typed arrays' internal methods read: [[ArrayBufferData]] and
/// [[ArrayBufferByteLength]] (the bytes, nil once detached),
/// [[ArrayBufferMaxByteLength]] of a resizable buffer, and whether it is
/// shared. What detaching, resizing, and transferring mean is the
/// interpreter's; the heap only holds the bytes and frees them with the
/// object.
///
/// ECMA-262 section 25.1: <https://tc39.es/ecma262/#sec-arraybuffer-objects>
public struct ArrayBufferData: Sendable {
  /// An ArrayBuffer's bytes, or nil once it is detached. Nil for a
  /// SharedArrayBuffer, whose bytes are in `sharedBlock`.
  private var unsharedBytes: [UInt8]?
  /// A SharedArrayBuffer's block, which other heaps may share; nil for an
  /// ArrayBuffer.
  public let sharedBlock: SharedDataBlock?
  /// The most a resizable buffer may grow to; nil for a fixed-length one.
  public var maxByteLength: Int?
  /// [[ArrayBufferIsImmutable]], from the immutable ArrayBuffer proposal:
  /// a typed array's elements over it are read-only.
  public var isImmutable = false

  /// A block of `byteLength` zero bytes, in a new Shared Data Block when
  /// `isShared`.
  public init(byteLength: Int, maxByteLength: Int? = nil, isShared: Bool = false) {
    if isShared {
      self.unsharedBytes = nil
      self.sharedBlock = SharedDataBlock(byteLength: byteLength)
    } else {
      self.unsharedBytes = [UInt8](repeating: 0, count: byteLength)
      self.sharedBlock = nil
    }
    self.maxByteLength = maxByteLength
  }

  /// A SharedArrayBuffer's data over a block another heap made: what an
  /// agent receiving a SharedArrayBuffer from another agent holds.
  public init(sharedBlock: SharedDataBlock, maxByteLength: Int? = nil) {
    self.unsharedBytes = nil
    self.sharedBlock = sharedBlock
    self.maxByteLength = maxByteLength
  }

  /// The bytes, or nil once the buffer is detached. A SharedArrayBuffer's
  /// are read and changed in its block's critical section, one access at a
  /// time.
  public var bytes: [UInt8]? {
    get {
      guard let sharedBlock else { return unsharedBytes }
      return sharedBlock.withCriticalSection { $0.bytes }
    }
    _modify {
      guard let sharedBlock else {
        yield &unsharedBytes
        return
      }
      sharedBlock.enterCriticalSection()
      var bytes: [UInt8]? = sharedBlock.storage
      sharedBlock.storage = []
      defer {
        sharedBlock.storage = bytes ?? []
        sharedBlock.leaveCriticalSection()
      }
      yield &bytes
    }
  }

  /// Whether this is a SharedArrayBuffer's block.
  public var isShared: Bool { sharedBlock != nil }

  /// IsDetachedBuffer ( arrayBuffer ).
  public var isDetached: Bool { bytes == nil }

  /// [[ArrayBufferByteLength]]: 0 once detached.
  public var byteLength: Int { bytes?.count ?? 0 }

  /// IsFixedLengthArrayBuffer ( arrayBuffer ).
  public var isFixedLength: Bool { maxByteLength == nil }
}

extension JSHeap {
  /// Whether `typedArray` views an immutable buffer.
  func isBackedByImmutableBuffer(_ typedArray: JSObject) -> Bool {
    guard let view = typedArrays[typedArray.index] else { return false }
    return arrayBuffers[view.buffer.index]?.isImmutable == true
  }
}

extension JSHeap {
  /// A new ordinary object holding `data`: what AllocateArrayBuffer and
  /// AllocateSharedArrayBuffer make once they have the prototype.
  ///
  /// ECMA-262 section 25.1.3.1: <https://tc39.es/ecma262/#sec-allocatearraybuffer>
  public mutating func makeArrayBuffer(_ data: ArrayBufferData, prototype: JSObject) -> JSObject {
    let buffer = makeObject(prototype: prototype)
    arrayBuffers[buffer.index] = data
    return buffer
  }

  /// The object's data block, or nil if it is not an ArrayBuffer or a
  /// SharedArrayBuffer. The bytes are copied only if the caller changes its
  /// copy.
  public func arrayBufferData(of object: JSObject) -> ArrayBufferData? {
    arrayBuffers[object.index]
  }

  /// Changes the object's data block in place, without copying its bytes,
  /// and returns what `body` returns; nil if it has none.
  @discardableResult
  public mutating func withArrayBufferData<Result, Failure: Error>(
    of object: JSObject,
    _ body: (inout ArrayBufferData) throws(Failure) -> Result
  ) throws(Failure) -> Result? {
    guard arrayBuffers[object.index] != nil else { return nil }
    return try body(&arrayBuffers[object.index]!)
  }
}
