import Foundation
import Infra
import Intl
import JSHeap
import JSNumerics

/// The String.prototype methods that make a changed copy: padding,
/// repeating, trimming, case, and normalization (ECMA-262 section 22.1.3).
extension JSRuntime {
  mutating func installStringTransforms(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "isWellFormed", 0, context, Self.stringIsWellFormed)
    defineMethod(prototype, "localeCompare", 1, context, Self.stringLocaleCompare)
    defineMethod(prototype, "normalize", 0, context, Self.stringNormalize)
    defineMethod(prototype, "padEnd", 1, context, Self.stringPad(atStart: false))
    defineMethod(prototype, "padStart", 1, context, Self.stringPad(atStart: true))
    defineMethod(prototype, "repeat", 1, context, Self.stringRepeat)
    defineMethod(prototype, "toLocaleLowerCase", 0, context, Self.stringCase(upper: false))
    defineMethod(prototype, "toLocaleUpperCase", 0, context, Self.stringCase(upper: true))
    defineMethod(prototype, "toLowerCase", 0, context, Self.stringCase(upper: false))
    defineMethod(prototype, "toUpperCase", 0, context, Self.stringCase(upper: true))
    defineMethod(prototype, "toWellFormed", 0, context, Self.stringToWellFormed)
    defineMethod(prototype, "trim", 0, context, Self.stringTrim(start: true, end: true))
    let trimEnd = defineMethod(
      prototype, "trimEnd", 0, context, Self.stringTrim(start: false, end: true))
    let trimStart = defineMethod(
      prototype, "trimStart", 0, context, Self.stringTrim(start: true, end: false))
    // Annex B: trimLeft and trimRight are the same function objects.
    defineBuiltinProperty(prototype, heap.propertyKey("trimLeft"), .object(trimStart))
    defineBuiltinProperty(prototype, heap.propertyKey("trimRight"), .object(trimEnd))
  }

  /// String.prototype.padEnd and padStart: StringPaddingBuiltinsImpl.
  ///
  /// ECMA-262 section 22.1.3.17.1: <https://tc39.es/ecma262/#sec-stringpaddingbuiltinsimpl>
  static func stringPad(atStart: Bool) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let units = try runtime.thisStringUnits(call, "String.prototype.padStart")
      let maximumLength = toLength(try runtime.toNumber(runtime.argument(call, 0)))
      guard maximumLength > units.count else { return runtime.stringValue(units) }
      let fillArgument = runtime.argument(call, 1)
      let filler = fillArgument.isUndefined ? [0x20] : try runtime.stringUnits(fillArgument)
      guard !filler.isEmpty else { return runtime.stringValue(units) }
      let fillLength = maximumLength - units.count
      try runtime.checkStringLength(maximumLength)
      let padding = (0..<fillLength).map { filler[$0 % filler.count] }
      return runtime.stringValue(atStart ? padding + units : units + padding)
    }
  }

  /// String.prototype.repeat ( count ).
  static func stringRepeat(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.repeat")
    let count = try runtime.integerArgument(call, 0)
    guard count >= 0, count.isFinite else {
      throw runtime.makeError(.rangeError, "Invalid count value: \(numberToString(count))")
    }
    if units.isEmpty || count == 0 { return runtime.stringValue([]) }
    // The length as a Double, since `count` may be far beyond any Int.
    guard Double(units.count) * count <= Double(runtime.maximumStringLength) else {
      throw runtime.makeError(.rangeError, "Invalid string length")
    }
    return runtime.stringValue(Array([[UInt16]](repeating: units, count: Int(count)).joined()))
  }

  /// TrimString ( string, where ), for trim, trimStart, and trimEnd.
  ///
  /// ECMA-262 section 22.1.3.32.1: <https://tc39.es/ecma262/#sec-trimstring>
  static func stringTrim(start: Bool, end: Bool) -> HostFunction {
    { runtime, call throws(JSThrow) in
      var units = try runtime.thisStringUnits(call, "String.prototype.trim")[...]
      if start { units = units.drop(while: Self.isWhiteSpaceOrLineTerminator) }
      if end {
        while let last = units.last, Self.isWhiteSpaceOrLineTerminator(last) { units.removeLast() }
      }
      return runtime.stringValue(units)
    }
  }

  /// WhiteSpace (12.2) or LineTerminator (12.3): what TrimString removes.
  static func isWhiteSpaceOrLineTerminator(_ unit: UInt16) -> Bool {
    switch unit {
    case 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0, 0x1680, 0x2000...0x200A, 0x2028, 0x2029,
      0x202F, 0x205F, 0x3000, 0xFEFF:
      true
    default: false
    }
  }

  /// String.prototype.toLowerCase and toUpperCase, and their locale forms,
  /// with the Unicode default case conversion. Lone surrogates are kept.
  static func stringCase(upper: Bool) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let units = try runtime.thisStringUnits(call, "String.prototype.toLowerCase")
      var result: [UInt16] = []
      for segment in Self.wellFormedSegments(units) {
        guard segment.isWellFormed else {
          result += segment.units
          continue
        }
        let text = String(decoding: segment.units, as: UTF16.self)
        result += Array((upper ? text.uppercased() : Self.lowercased(text)).utf16)
      }
      return runtime.stringValue(result)
    }
  }

  /// The default lowercase of well-formed text, with SpecialCasing's
  /// Final_Sigma: a capital sigma after a cased letter, and not before one
  /// (case-ignorable characters aside), becomes a final sigma.
  ///
  /// Unicode section 3.13, Table 3-17: <https://www.unicode.org/versions/latest/core-spec/chapter-3/#G54277>
  static func lowercased(_ text: String) -> String {
    let scalars = Array(text.unicodeScalars)
    guard scalars.contains("\u{03A3}") else { return text.lowercased() }
    var result = ""
    var start = 0
    for index in scalars.indices where scalars[index] == "\u{03A3}" {
      result += String(String.UnicodeScalarView(scalars[start..<index])).lowercased()
      result += isFinalSigma(scalars, at: index) ? "\u{03C2}" : "\u{03C3}"
      start = index + 1
    }
    return result + String(String.UnicodeScalarView(scalars[start...])).lowercased()
  }

  /// Whether the sigma at `index` meets the Final_Sigma condition.
  static func isFinalSigma(_ scalars: [Unicode.Scalar], at index: Int) -> Bool {
    let before = scalars[..<index].reversed().first { !$0.properties.isCaseIgnorable }
    let after = scalars[(index + 1)...].first { !$0.properties.isCaseIgnorable }
    return before?.properties.isCased == true && after?.properties.isCased != true
  }

  /// The string split into runs of well-formed UTF-16 and single lone
  /// surrogates.
  static func wellFormedSegments(_ units: [UInt16]) -> [(units: [UInt16], isWellFormed: Bool)] {
    var segments: [(units: [UInt16], isWellFormed: Bool)] = []
    var run: [UInt16] = []
    var position = 0
    while position < units.count {
      let (codePoint, count) = codePoint(in: units, at: position)
      if count == 1, (0xD800...0xDFFF).contains(codePoint) {
        if !run.isEmpty { segments.append((run, true)) }
        run = []
        segments.append(([units[position]], false))
      } else {
        run += units[position..<position + count]
      }
      position += count
    }
    if !run.isEmpty { segments.append((run, true)) }
    return segments
  }

  /// String.prototype.isWellFormed ( ).
  static func stringIsWellFormed(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.isWellFormed")
    return .boolean(units.isScalarValueString)
  }

  /// String.prototype.toWellFormed ( ): each lone surrogate becomes U+FFFD, as Infra's
  /// convert to a scalar value string makes it.
  static func stringToWellFormed(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.toWellFormed")
    return runtime.stringValue(Array(units.convertedToScalarValueString().utf16))
  }

  /// String.prototype.normalize ( [ form ] ), with Foundation's
  /// normalization.
  static func stringNormalize(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.normalize")
    let formArgument = runtime.argument(call, 0)
    let form =
      formArgument.isUndefined
      ? "NFC" : String(decoding: try runtime.stringUnits(formArgument), as: UTF16.self)
    guard ["NFC", "NFD", "NFKC", "NFKD"].contains(form) else {
      throw runtime.makeError(
        .rangeError, "The normalization form should be one of NFC, NFD, NFKC, NFKD")
    }
    var result: [UInt16] = []
    for segment in wellFormedSegments(units) {
      guard segment.isWellFormed else {
        result += segment.units
        continue
      }
      result += Array(Self.normalized(String(decoding: segment.units, as: UTF16.self), form).utf16)
    }
    return runtime.stringValue(result)
  }

  static func normalized(_ text: String, _ form: String) -> String {
    switch form {
    case "NFD": text.decomposedStringWithCanonicalMapping
    case "NFKC": text.precomposedStringWithCompatibilityMapping
    case "NFKD": text.decomposedStringWithCompatibilityMapping
    default: text.precomposedStringWithCanonicalMapping
    }
  }

  /// String.prototype.localeCompare ( that [ , locales [ , options ] ] ):
  /// the two strings compared by a new Intl.Collator.
  ///
  /// ECMA-402 section 19.1.1: <https://tc39.es/ecma402/#sup-String.prototype.localeCompare>
  static func stringLocaleCompare(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.localeCompare")
    let that = try runtime.stringUnits(runtime.argument(call, 0))
    let record = try runtime.initializeCollator(
      locales: runtime.argument(call, 1), options: runtime.argument(call, 2))
    let collator = Collator(record.options)
    let left = String(decoding: units, as: UTF16.self)
    let right = String(decoding: that, as: UTF16.self)
    return .number(Double(collator.compare(left, right)))
  }
}
