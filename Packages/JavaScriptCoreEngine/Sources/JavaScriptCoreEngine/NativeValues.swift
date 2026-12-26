import DOM
import JavaScriptCore

/// The arguments a binding script passed to a native function. Nodes cross as the handles
/// ``DOMBindings`` gives them; the scripts in `Bindings/` have already checked that each
/// is a node, so a missing one is answered with nothing rather than an exception.
@MainActor
struct NativeArguments {
  let values: [JSValue]
  unowned let bindings: DOMBindings

  func node(_ index: Int) -> NodeID? {
    guard index < values.count else { return nil }
    return bindings.node(for: values[index])
  }

  /// An `Attr` node, from the handle its wrapper holds.
  func attribute(_ index: Int) -> AttributeNodeID? {
    guard index < values.count else { return nil }
    return bindings.attributeHandles.attribute(for: values[index])
  }

  func string(_ index: Int) -> String {
    guard index < values.count else { return "undefined" }
    return values[index].toString() ?? ""
  }

  /// A string, or nil for `null` and `undefined`.
  func optionalString(_ index: Int) -> String? {
    guard index < values.count, !values[index].isNull, !values[index].isUndefined else {
      return nil
    }
    return values[index].toString()
  }

  /// A whole number the binding script has already converted, such as an `unsigned long`.
  func integer(_ index: Int) -> Int {
    guard index < values.count else { return 0 }
    return Int(values[index].toDouble())
  }

  func boolean(_ index: Int) -> Bool {
    guard index < values.count else { return false }
    return values[index].toBool()
  }

  /// An array of strings.
  func strings(_ index: Int) -> [String] {
    guard index < values.count, let length = values[index].forProperty("length")?.toInt32()
    else { return [] }
    return (0..<Int(length)).map { values[index].atIndex($0)?.toString() ?? "" }
  }

  /// An array of nodes and strings, as `append()` and `prepend()` take them.
  func nodesOrStrings(_ index: Int) -> [NodeOrString] {
    guard index < values.count, let length = values[index].forProperty("length")?.toInt32()
    else { return [] }
    return (0..<Int(length)).compactMap { position in
      guard let value = values[index].atIndex(position) else { return nil }
      if value.isString { return .string(value.toString() ?? "") }
      return bindings.node(for: value).map { .node($0) }
    }
  }
}

/// What a native function returns, turned into a JavaScript value in one place.
enum NativeResult {
  /// An `Attr` node, as its handle; nil is `null`.
  case attribute(AttributeNodeID?)
  case boolean(Bool)
  case node(NodeID?)
  case nodes([NodeID])
  case nothing
  case number(Int)
  /// A native object, which the script holds as an opaque wrapper that keeps it alive; nil
  /// is `null`.
  case object(NSObject?)
  /// A range and a node, as `[startNode, startOffset, endNode, endOffset, node]`, the nodes
  /// as handles; a nil node is `null`.
  case range(StaticRange, NodeID?)
  case string(String?)
  case strings([String])
}
