/// The embedder's part in marking. During a collection the heap calls the
/// tracer once for every marked object that carries host data, and the
/// tracer marks whatever else that object keeps alive.
///
/// Bindings uses this for DOM wrappers: an object whose host data is a
/// `NodeID` keeps alive the wrappers of every node in the same tree, and the
/// tracer learns which trees are alive so `DOMTree` can sweep the rest.
public protocol HostTracer {
  mutating func trace(_ object: JSObject, hostData: UInt64, marker: inout HostMarker)
}

/// What a host tracer marks with.
public struct HostMarker {
  var values: [JSValue] = []

  /// Keeps `value` alive through this collection.
  public mutating func mark(_ value: JSValue) {
    values.append(value)
  }
}

/// The tracer of an embedder with no host data.
struct NoHostTracer: HostTracer {
  func trace(_ object: JSObject, hostData: UInt64, marker: inout HostMarker) {}
}
