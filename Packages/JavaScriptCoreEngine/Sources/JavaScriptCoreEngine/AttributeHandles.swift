import DOM
import JavaScriptCore

/// The handles `Attr` nodes cross to the binding scripts as: small integers handed out once
/// per node, as ``DOMBindings`` hands them out for the tree's nodes. An `Attr` is not a
/// `NodeID`, so it has handles of its own, and the scripts keep a wrapper per handle apart
/// from the nodes'.
@MainActor
final class AttributeHandles {
  private var attributes: [AttributeNodeID] = []
  private var handles: [AttributeNodeID: Int] = [:]

  func handle(for attribute: AttributeNodeID) -> Int {
    if let handle = handles[attribute] { return handle }
    attributes.append(attribute)
    handles[attribute] = attributes.count - 1
    return attributes.count - 1
  }

  func attribute(for value: JSValue) -> AttributeNodeID? {
    guard value.isNumber else { return nil }
    let handle = Int(value.toInt32())
    return attributes.indices.contains(handle) ? attributes[handle] : nil
  }
}
