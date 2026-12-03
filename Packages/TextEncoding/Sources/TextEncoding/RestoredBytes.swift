/// The bytes a decoder has restored to its input, to be read again before any
/// new input.
///
/// This is the front of the standard's I/O queue of bytes; the rest of the
/// queue is whatever input has not been read yet.
///
/// https://encoding.spec.whatwg.org/#concept-stream-prepend
struct RestoredBytes: Sendable {
  /// In reverse reading order: the last element is read first.
  private var reversedBytes: [UInt8] = []

  var isEmpty: Bool { reversedBytes.isEmpty }

  /// Restores one item. Restoring end-of-queue (`nil`) does nothing: the
  /// reader finds end-of-queue again by itself.
  mutating func restore(_ byte: UInt8?) {
    guard let byte else { return }
    reversedBytes.append(byte)
  }

  /// Restores a list of bytes, to be read again in the order given.
  mutating func restore(_ bytes: [UInt8]) {
    reversedBytes.append(contentsOf: bytes.reversed())
  }

  /// Reads the next restored byte, if there is one.
  mutating func next() -> UInt8? {
    reversedBytes.popLast()
  }

  mutating func removeAll() {
    reversedBytes.removeAll()
  }
}
