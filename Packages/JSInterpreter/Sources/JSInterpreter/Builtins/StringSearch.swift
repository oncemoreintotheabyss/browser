import JSHeap
import JSNumerics

/// The String.prototype methods that look for a substring (ECMA-262 section
/// 22.1.3).
extension JSRuntime {
  mutating func installStringSearch(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "endsWith", 1, context, Self.stringEndsWith)
    defineMethod(prototype, "includes", 1, context, Self.stringIncludes)
    defineMethod(prototype, "indexOf", 1, context, Self.stringIndexOf)
    defineMethod(prototype, "lastIndexOf", 1, context, Self.stringLastIndexOf)
    defineMethod(prototype, "startsWith", 1, context, Self.stringStartsWith)
  }

  /// StringIndexOf ( string, searchValue, fromIndex ): the first position
  /// at or after `from` where `search` occurs, or nil.
  ///
  /// ECMA-262 section 6.1.4.1: <https://tc39.es/ecma262/#sec-stringindexof>
  static func indexOf(_ search: [UInt16], in units: [UInt16], from: Int) -> Int? {
    if search.isEmpty, from <= units.count { return from }
    guard search.count <= units.count, from <= units.count - search.count else { return nil }
    for position in from...(units.count - search.count)
    where units[position..<position + search.count].elementsEqual(search) {
      return position
    }
    return nil
  }

  /// IsRegExp ( argument ): an object whose @@match is truthy, or, when it
  /// is undefined, a RegExp object.
  ///
  /// ECMA-262 section 7.2.8: <https://tc39.es/ecma262/#sec-isregexp>
  mutating func isRegExp(_ value: JSValue) throws(JSThrow) -> Bool {
    guard let object = value.object else { return false }
    let matcher = try get(object, .symbol(symbols.match), receiver: value)
    if !matcher.isUndefined { return toBoolean(matcher) }
    return isRegExpObject(value)
  }

  /// Whether `value` has [[RegExpMatcher]]. No object does until RegExp
  /// objects exist.
  func isRegExpObject(_ value: JSValue) -> Bool {
    false
  }

  /// The search string of `includes`, `startsWith`, and `endsWith`, which
  /// may not be a regular expression.
  private mutating func searchString(_ call: HostCall, _ method: String) throws(JSThrow)
    -> [UInt16]
  {
    let value = argument(call, 0)
    if try isRegExp(value) {
      throw makeError(.typeError, "First argument to \(method) must not be a regular expression")
    }
    return try stringUnits(value)
  }

  /// String.prototype.endsWith ( searchString [ , endPosition ] ).
  static func stringEndsWith(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.endsWith")
    let search = try runtime.searchString(call, "String.prototype.endsWith")
    let endArgument = runtime.argument(call, 1)
    let end =
      endArgument.isUndefined
      ? units.count : Int(min(max(try runtime.integerArgument(call, 1), 0), Double(units.count)))
    let start = end - search.count
    guard start >= 0 else { return .boolean(false) }
    return .boolean(units[start..<end].elementsEqual(search))
  }

  /// String.prototype.includes ( searchString [ , position ] ).
  static func stringIncludes(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.includes")
    let search = try runtime.searchString(call, "String.prototype.includes")
    let start = Int(min(max(try runtime.integerArgument(call, 1), 0), Double(units.count)))
    return .boolean(indexOf(search, in: units, from: start) != nil)
  }

  /// String.prototype.indexOf ( searchString [ , position ] ).
  static func stringIndexOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.indexOf")
    let search = try runtime.stringUnits(runtime.argument(call, 0))
    let start = Int(min(max(try runtime.integerArgument(call, 1), 0), Double(units.count)))
    return .number(indexOf(search, in: units, from: start).map(Double.init) ?? -1)
  }

  /// String.prototype.lastIndexOf ( searchString [ , position ] ).
  static func stringLastIndexOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.lastIndexOf")
    let search = try runtime.stringUnits(runtime.argument(call, 0))
    let position = try runtime.toNumber(runtime.argument(call, 1))
    let limit = position.isNaN ? Double.infinity : toIntegerOrInfinity(position)
    let start = Int(min(max(limit, 0), Double(units.count)))
    guard search.count <= units.count else { return .number(-1) }
    for candidate in stride(from: min(start, units.count - search.count), through: 0, by: -1)
    where units[candidate..<candidate + search.count].elementsEqual(search) {
      return .number(Double(candidate))
    }
    return .number(-1)
  }

  /// String.prototype.startsWith ( searchString [ , position ] ).
  static func stringStartsWith(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.startsWith")
    let search = try runtime.searchString(call, "String.prototype.startsWith")
    let start = Int(min(max(try runtime.integerArgument(call, 1), 0), Double(units.count)))
    guard start + search.count <= units.count else { return .boolean(false) }
    return .boolean(units[start..<start + search.count].elementsEqual(search))
  }
}
