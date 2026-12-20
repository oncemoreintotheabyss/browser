extension InfraValue {
  /// "Serialize an Infra value to a JSON string": the text `JSON.stringify` gives for the
  /// value once it is a JavaScript value, with no white space. A map's array-index keys come
  /// first, from lowest to highest, as an object's properties do.
  ///
  /// `numberToString` writes a finite number, and should be JSNumerics' Number::toString;
  /// NaN and the infinities are written as `null` without it.
  ///
  /// https://infra.spec.whatwg.org/#serialize-an-infra-value-to-a-json-string
  public func serializeToJSONString(numberToString: (Double) -> String) -> String {
    var output = ""
    write(to: &output, numberToString: numberToString)
    return output
  }

  /// "Serialize an Infra value to JSON bytes": the UTF-8 of `serializeToJSONString`.
  ///
  /// https://infra.spec.whatwg.org/#serialize-an-infra-value-to-json-bytes
  public func serializeToJSONBytes(numberToString: (Double) -> String) -> [UInt8] {
    Array(serializeToJSONString(numberToString: numberToString).utf8)
  }

  private func write(to output: inout String, numberToString: (Double) -> String) {
    switch self {
    case .boolean(let boolean): output += boolean ? "true" : "false"
    case .list(let list): write(list, to: &output, numberToString: numberToString)
    case .null: output += "null"
    case .number(let number): output += number.isFinite ? numberToString(number) : "null"
    case .orderedMap(let map): write(map, to: &output, numberToString: numberToString)
    case .string(let string): output += quotedJSONString(string)
    }
  }

  private func write(
    _ list: [InfraValue], to output: inout String, numberToString: (Double) -> String
  ) {
    output += "["
    for (index, element) in list.enumerated() {
      if index > 0 { output += "," }
      element.write(to: &output, numberToString: numberToString)
    }
    output += "]"
  }

  private func write(
    _ map: OrderedMap, to output: inout String, numberToString: (Double) -> String
  ) {
    output += "{"
    for (index, entry) in map.entriesInPropertyOrder.enumerated() {
      if index > 0 { output += "," }
      output += quotedJSONString(entry.key)
      output += ":"
      entry.value.write(to: &output, numberToString: numberToString)
    }
    output += "}"
  }
}
