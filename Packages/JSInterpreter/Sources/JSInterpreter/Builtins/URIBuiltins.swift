import JSHeap

/// The URI handling functions on the global object (ECMA-262 section 19.2.6).
extension JSRuntime {
  mutating func installURIBuiltins(_ context: inout RealmContext) {
    let global = context.realm.globalObject
    defineMethod(global, "decodeURI", 1, context, Self.decodeURI)
    defineMethod(global, "decodeURIComponent", 1, context, Self.decodeURIComponent)
    defineMethod(global, "encodeURI", 1, context, Self.encodeURI)
    defineMethod(global, "encodeURIComponent", 1, context, Self.encodeURIComponent)
  }

  /// decodeURI ( encodedURI ).
  ///
  /// ECMA-262 section 19.2.6.1: <https://tc39.es/ecma262/#sec-decodeuri-encodeduri>
  static func decodeURI(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let units = try runtime.stringUnits(runtime.argument(call, 0))
    let preserved = URIEncoding.reservedAndNumberSign
    guard let decoded = URIDecoding.decode(units, preserveEscapeSet: preserved) else {
      throw runtime.makeError(.uriError, "URI malformed")
    }
    return runtime.stringValue(decoded)
  }

  /// decodeURIComponent ( encodedURIComponent ).
  ///
  /// ECMA-262 section 19.2.6.2: <https://tc39.es/ecma262/#sec-decodeuricomponent-encodeduricomponent>
  static func decodeURIComponent(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.stringUnits(runtime.argument(call, 0))
    guard let decoded = URIDecoding.decode(units, preserveEscapeSet: []) else {
      throw runtime.makeError(.uriError, "URI malformed")
    }
    return runtime.stringValue(decoded)
  }

  /// encodeURI ( uri ).
  ///
  /// ECMA-262 section 19.2.6.3: <https://tc39.es/ecma262/#sec-encodeuri-uri>
  static func encodeURI(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let units = try runtime.stringUnits(runtime.argument(call, 0))
    let unescaped = URIEncoding.reservedAndNumberSign
    guard let encoded = URIEncoding.encode(units, extraUnescaped: unescaped) else {
      throw runtime.makeError(.uriError, "URI malformed")
    }
    return runtime.stringValue(encoded)
  }

  /// encodeURIComponent ( uriComponent ).
  ///
  /// ECMA-262 section 19.2.6.4: <https://tc39.es/ecma262/#sec-encodeuricomponent-uricomponent>
  static func encodeURIComponent(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.stringUnits(runtime.argument(call, 0))
    guard let encoded = URIEncoding.encode(units, extraUnescaped: []) else {
      throw runtime.makeError(.uriError, "URI malformed")
    }
    return runtime.stringValue(encoded)
  }
}
