/// CanonicalNumericIndexString ( arg ): the Number a String is the canonical
/// spelling of, or `nil` (the specification's `undefined`) when it is not one.
///
/// A String is canonical when it is exactly what Number::toString writes for
/// some Number, or is "-0". So "1", "1.5", "1e+21", "NaN" and "-Infinity" are
/// canonical; "01", "1.0", "+1", "1e21" and " 1" are not. Typed arrays use
/// this to tell numeric property keys from named ones.
///
/// `string` is the String's UTF-16 code units.
///
/// ECMA-262 section 7.1.23: <https://tc39.es/ecma262/#sec-canonicalnumericindexstring>
public func canonicalNumericIndexString(_ string: some BidirectionalCollection<UInt16>) -> Double? {
  if string.elementsEqual("-0".utf16) { return -0.0 }
  let number = stringToNumber(string)
  guard string.elementsEqual(numberToString(number).utf16) else { return nil }
  return number
}
