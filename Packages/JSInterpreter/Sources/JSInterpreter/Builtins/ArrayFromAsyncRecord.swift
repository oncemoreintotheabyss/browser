import JSHeap

/// Where Array.fromAsync's abstract closure is suspended: which Await the
/// settled value answers.
enum ArrayFromAsyncPhase: Int {
  /// The iterator's `next` result (step 3.h.iv.4).
  case awaitingNextResult
  /// The mapper's result for an iterated value (step 3.h.iv.9.c).
  case awaitingMappedValue
  /// An element of an array-like (step 3.i.vii.3).
  case awaitingElement
  /// The mapper's result for an element of an array-like (step 3.i.vii.4.b).
  case awaitingMappedElement
  /// The result of the iterator's `return` (AsyncIteratorClose); then the
  /// promise rejects with `error`.
  case closing
}

/// What Array.fromAsync's abstract closure captures and where it is, as
/// Swift values. The specification writes it as an async abstract closure
/// (AsyncFunctionStart); here each Await ends a step, and the promise
/// reactions resume from this record.
struct ArrayFromAsyncRecord {
  /// The promise Array.fromAsync returned, settled when the closure ends.
  var capability: PromiseCapability
  /// A, the array being filled.
  var array: JSValue = .undefined
  /// k.
  var index = 0
  /// The mapper, undefined for none.
  var mapper: JSValue
  var thisArgument: JSValue
  /// The async iterator and its `next` method; undefined for an array-like.
  var iterator: JSValue = .undefined
  var next: JSValue = .undefined
  /// The array-like and its length; undefined and 0 for an iterable.
  var arrayLike: JSValue = .undefined
  var length = 0
  var phase = ArrayFromAsyncPhase.awaitingNextResult
  /// The throw completion AsyncIteratorClose rejects with once `return`'s
  /// result settles.
  var error: JSValue = .undefined

  static let width = 13

  init(capability: PromiseCapability, mapper: JSValue, thisArgument: JSValue) {
    self.capability = capability
    self.mapper = mapper
    self.thisArgument = thisArgument
  }

  init?(_ slots: InternalSlots) {
    guard slots.kind == InternalSlotKind.arrayFromAsync.rawValue, slots.values.count == Self.width,
      let phase = ArrayFromAsyncPhase(rawValue: Int(slots.values[11].number ?? -1))
    else { return nil }
    let values = slots.values
    capability = PromiseCapability(promise: values[0], resolve: values[1], reject: values[2])
    array = values[3]
    index = Int(values[4].number ?? 0)
    mapper = values[5]
    thisArgument = values[6]
    iterator = values[7]
    next = values[8]
    arrayLike = values[9]
    length = Int(values[10].number ?? 0)
    self.phase = phase
    error = values[12]
  }

  var values: [JSValue] {
    capability.values + [
      array, .number(Double(index)), mapper, thisArgument, iterator, next, arrayLike,
      .number(Double(length)), .number(Double(phase.rawValue)), error,
    ]
  }

  var isMapping: Bool { !mapper.isUndefined }
}
