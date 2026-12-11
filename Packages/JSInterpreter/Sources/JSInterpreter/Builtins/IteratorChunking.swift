import JSHeap
import JSNumerics

/// Iterator.prototype.chunks and windows, from the iterator-chunking
/// proposal: Iterator Helpers that yield arrays of consecutive values.
///
/// Proposal: <https://tc39.es/proposal-iterator-chunking/>
extension JSRuntime {
  mutating func installIteratorChunking(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "chunks", 1, context, Self.iteratorChunks)
    defineMethod(prototype, "windows", 1, context, Self.iteratorWindows)
  }

  /// Iterator.prototype.chunks ( chunkSize ).
  static func iteratorChunks(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let object = try runtime.thisObject(call, "Iterator.prototype.chunks")
    let size = try runtime.chunkSize(runtime.argument(call, 0), closing: call.this)
    let (iterator, next) = try runtime.iteratorDirect(object)
    return runtime.makeIteratorHelper(
      IteratorHelperRecord(iterator: iterator, next: next, kind: .chunks, argument: size))
  }

  /// Iterator.prototype.windows ( windowSize [ , undersized ] ).
  static func iteratorWindows(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let object = try runtime.thisObject(call, "Iterator.prototype.windows")
    let size = try runtime.chunkSize(runtime.argument(call, 0), closing: call.this)
    let undersized = runtime.argument(call, 1)
    let kind: IteratorHelperKind
    switch undersized.string.map({ runtime.heap.repairedSwiftString(of: $0) }) {
    case nil where undersized.isUndefined, "only-full": kind = .windows
    case "allow-partial": kind = .windowsAllowingPartial
    default:
      runtime.closeIteratorAfterThrow(call.this)
      throw runtime.makeError(
        .typeError,
        "Iterator.prototype.windows: undersized must be \"only-full\" or \"allow-partial\"")
    }
    let (iterator, next) = try runtime.iteratorDirect(object)
    return runtime.makeIteratorHelper(
      IteratorHelperRecord(iterator: iterator, next: next, kind: kind, argument: size))
  }

  /// A chunk or window size: an integral Number from 1 to 2^32 - 1, not
  /// coerced, or the TypeError or RangeError thrown after closing the
  /// iterator.
  private mutating func chunkSize(_ value: JSValue, closing iterator: JSValue) throws(JSThrow)
    -> JSValue
  {
    guard let number = value.number, number.isFinite, toIntegerOrInfinity(number) == number else {
      closeIteratorAfterThrow(iterator)
      throw makeError(.typeError, "The size of a chunk or window must be an integer")
    }
    guard number >= 1, number <= Double(UInt32.max) else {
      closeIteratorAfterThrow(iterator)
      throw makeError(.rangeError, "The size of a chunk or window must be from 1 to 2^32 - 1")
    }
    return .number(number)
  }

  /// chunks' closure: the next full chunk, or the partial one left when
  /// the iterator is done.
  mutating func stepChunks(_ helper: JSObject, _ record: inout IteratorHelperRecord)
    throws(JSThrow) -> JSValue?
  {
    guard record.iterator.isObject else { return nil }
    let size = Int(record.argument.number ?? 1)
    record.sources = []
    while true {
      try countStep()
      guard let value = try iteratorStepValue(record.iterator, next: record.next) else {
        return try finishChunking(&record, yieldingBuffer: !record.sources.isEmpty)
      }
      record.sources.append(value)
      saveIteratorHelper(helper, record)
      if record.sources.count == size { return try arrayFromList(record.sources) }
    }
  }

  /// windows' closure: the next window, sliding by one value, or the
  /// partial one when the iterator ran out before filling the first and
  /// `undersized` is "allow-partial".
  mutating func stepWindows(_ helper: JSObject, _ record: inout IteratorHelperRecord)
    throws(JSThrow) -> JSValue?
  {
    guard record.iterator.isObject else { return nil }
    let size = Int(record.argument.number ?? 1)
    while true {
      try countStep()
      guard let value = try iteratorStepValue(record.iterator, next: record.next) else {
        let isPartial = !record.sources.isEmpty && record.sources.count < size
        return try finishChunking(
          &record, yieldingBuffer: isPartial && record.kind == .windowsAllowingPartial)
      }
      if record.sources.count == size { record.sources.removeFirst() }
      record.sources.append(value)
      saveIteratorHelper(helper, record)
      if record.sources.count == size { return try arrayFromList(record.sources) }
    }
  }

  /// The end of chunks' and windows' closures: the buffer as a last array,
  /// or nothing. The underlying iterator is done, so `return` no longer
  /// closes it.
  private mutating func finishChunking(
    _ record: inout IteratorHelperRecord,
    yieldingBuffer: Bool
  ) throws(JSThrow) -> JSValue? {
    record.iterator = .undefined
    record.next = .undefined
    let last = yieldingBuffer ? try arrayFromList(record.sources) : nil
    record.sources = []
    return last
  }
}
