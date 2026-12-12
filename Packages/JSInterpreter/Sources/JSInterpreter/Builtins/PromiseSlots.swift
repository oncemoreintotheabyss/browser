import JSHeap

/// Where a promise keeps its internal slots: `values` of its
/// `InternalSlotKind.promise`.
enum PromiseSlot {
  /// [[PromiseState]], a `PromiseState` raw value.
  static let state = 0
  /// [[PromiseResult]].
  static let result = 1
  /// [[PromiseIsHandled]], a boolean.
  static let isHandled = 2
  /// [[PromiseFulfillReactions]] and [[PromiseRejectReactions]], which are
  /// always added in pairs: `PromiseReactionPair.width` values for each
  /// pair, from here to the end.
  static let reactions = 3
}

/// [[PromiseState]].
enum PromiseState: Double {
  case pending = 0
  case fulfilled = 1
  case rejected = 2
}

/// PromiseCapability Record: a promise and the functions that resolve or
/// reject it. A reaction with no capability (Await's) has undefined in all
/// three.
///
/// ECMA-262 section 27.2.1.1: <https://tc39.es/ecma262/#sec-promisecapability-records>
struct PromiseCapability {
  var promise: JSValue
  var resolve: JSValue
  var reject: JSValue

  static let none = PromiseCapability(promise: .undefined, resolve: .undefined, reject: .undefined)

  var values: [JSValue] { [promise, resolve, reject] }
}

/// The fulfill and reject PromiseReaction Records PerformPromiseThen adds
/// together: one capability and a handler for each outcome, undefined for
/// an empty handler.
///
/// ECMA-262 section 27.2.1.2: <https://tc39.es/ecma262/#sec-promisereaction-records>
struct PromiseReactionPair {
  var capability: PromiseCapability
  var onFulfilled: JSValue
  var onRejected: JSValue

  static let width = 5

  var values: [JSValue] { capability.values + [onFulfilled, onRejected] }

  init(capability: PromiseCapability, onFulfilled: JSValue, onRejected: JSValue) {
    self.capability = capability
    self.onFulfilled = onFulfilled
    self.onRejected = onRejected
  }

  init(_ values: ArraySlice<JSValue>) {
    let start = values.startIndex
    capability = PromiseCapability(
      promise: values[start], resolve: values[start + 1], reject: values[start + 2])
    onFulfilled = values[start + 3]
    onRejected = values[start + 4]
  }
}

extension JSRuntime {
  /// IsPromise ( x ).
  ///
  /// ECMA-262 section 27.2.1.6: <https://tc39.es/ecma262/#sec-ispromise>
  func isPromise(_ value: JSValue) -> Bool {
    hasSlots(value, .promise)
  }

  /// A promise's [[PromiseState]].
  func promiseState(_ promise: JSObject) -> PromiseState {
    let state = heap.internalSlots(of: promise)?.values[PromiseSlot.state].number ?? 0
    return PromiseState(rawValue: state) ?? .pending
  }

  /// A new pending promise with no reactions, from `prototype`.
  mutating func makePromise(prototype: JSObject) -> JSObject {
    makeObject(
      prototype: prototype, slots: .promise,
      values: [.number(PromiseState.pending.rawValue), .undefined, .boolean(false)])
  }
}
