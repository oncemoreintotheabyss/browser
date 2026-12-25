import Intl
import JSHeap

/// Intl.Collator.prototype's `compare` and `resolvedOptions`.
extension JSRuntime {
  /// get Intl.Collator.prototype.compare: [[BoundCompare]], made the first
  /// time it is read.
  ///
  /// ECMA-402 section 10.3.3: <https://tc39.es/ecma402/#sec-intl.collator.prototype.compare>
  static func collatorCompareGetter(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (collator, _) = try runtime.thisCollator(call, "compare")
    let bound = runtime.boundCompare(of: collator)
    if !bound.isUndefined { return bound }
    let function = runtime.makeClosure(
      .collatorCompareFunction, length: 2, data: .object(collator))
    runtime.setBoundCompare(function, of: collator)
    return .object(function)
  }

  /// A Collator Compare Function: the Collator it was made for compares its
  /// two arguments as strings.
  ///
  /// ECMA-402 section 10.3.3.1: <https://tc39.es/ecma402/#sec-collator-compare-functions>
  static func collatorCompareFunction(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let record = runtime.collatorRecord(of: call.data) else { return .undefined }
    let first = try runtime.toString(runtime.argument(call, 0))
    let second = try runtime.toString(runtime.argument(call, 1))
    let collator = Collator(record.options)
    let result = collator.compare(
      runtime.heap.repairedSwiftString(of: first), runtime.heap.repairedSwiftString(of: second))
    return .number(Double(result))
  }

  /// Intl.Collator.prototype.resolvedOptions ( ), in Table 4's order.
  ///
  /// ECMA-402 section 10.3.4: <https://tc39.es/ecma402/#sec-intl.collator.prototype.resolvedoptions>
  static func collatorResolvedOptions(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, record) = try runtime.thisCollator(call, "resolvedOptions")
    let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(object))
    let options = record.options
    let strings = [
      ("locale", record.locale), ("usage", options.usage.rawValue),
      ("sensitivity", options.sensitivity.rawValue),
    ]
    var values = strings.map { ($0.0, JSValue.string(runtime.heap.makeString($0.1))) }
    values += [
      ("ignorePunctuation", options.ignorePunctuation ? .true : .false),
      ("collation", .string(runtime.heap.makeString(options.collation))),
      ("numeric", options.numeric ? .true : .false),
      ("caseFirst", .string(runtime.heap.makeString(options.caseFirst.rawValue))),
    ]
    for (name, value) in values {
      try runtime.createDataPropertyOrThrow(object, runtime.heap.propertyKey(name), value)
    }
    return .object(object)
  }
}
