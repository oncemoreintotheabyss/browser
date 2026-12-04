/// The buffer source types, each with its IDL spelling as its raw value.
///
/// https://webidl.spec.whatwg.org/#idl-buffer-source-types
public enum IDLBufferRelatedType: String, Sendable, Codable, Hashable, CaseIterable {
  case arrayBuffer = "ArrayBuffer"
  case bigInt64Array = "BigInt64Array"
  case bigUint64Array = "BigUint64Array"
  case dataView = "DataView"
  case float16Array = "Float16Array"
  case float32Array = "Float32Array"
  case float64Array = "Float64Array"
  case int16Array = "Int16Array"
  case int32Array = "Int32Array"
  case int8Array = "Int8Array"
  case sharedArrayBuffer = "SharedArrayBuffer"
  case uint16Array = "Uint16Array"
  case uint32Array = "Uint32Array"
  case uint8Array = "Uint8Array"
  case uint8ClampedArray = "Uint8ClampedArray"

  /// https://webidl.spec.whatwg.org/#dfn-typed-array-type
  public var isTypedArray: Bool {
    self != .arrayBuffer && self != .sharedArrayBuffer && self != .dataView
  }
}
