import JSHeap

/// A DataView's internal slots, read from its `InternalSlotKind.dataView`
/// values.
struct DataViewSlots {
  /// [[ViewedArrayBuffer]].
  let buffer: JSObject
  /// [[ByteOffset]].
  let offset: Int
  /// [[ByteLength]]: nil for `auto`, a view that tracks a resizable
  /// buffer's length.
  let length: Int?
}
