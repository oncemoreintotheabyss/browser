import Foundation
import JavaScriptCore
import ScriptEngineInterface

/// The `Sanitizer` class's values as they cross between its script and the page's
/// ``HTMLSanitizing``.
///
/// A configuration comes from the script as an array of its ten members in the order
/// `SanitizerConfig` declares them, each null when it is not there; it goes back as a
/// dictionary of the members that are there, which the script puts in Web IDL's order.
@MainActor
enum SanitizerValues {
  /// A configuration the script converted, or nil for anything else.
  static func dictionary(_ value: JSValue) -> SanitizerDictionary? {
    guard value.isArray else { return nil }
    let member = { (position: Int) -> JSValue? in
      guard let found = value.atIndex(position), !found.isNull, !found.isUndefined else {
        return nil
      }
      return found
    }
    return SanitizerDictionary(
      elements: member(0).map { list($0).map(element) },
      removeElements: member(1).map { list($0).map(item) },
      replaceWithChildrenElements: member(2).map { list($0).map(item) },
      processingInstructions: member(3).map { list($0).map(target) },
      removeProcessingInstructions: member(4).map { list($0).map(target) },
      attributes: member(5).map { list($0).map(item) },
      removeAttributes: member(6).map { list($0).map(item) },
      comments: member(7)?.toBool(),
      dataAttributes: member(8)?.toBool(),
      javascriptURLs: member(9)?.toBool())
  }

  /// A name: a string, or `[name, namespace]`.
  static func item(_ value: JSValue) -> SanitizerItem {
    guard value.isArray else { return .string(value.toString() ?? "") }
    let namespace = value.atIndex(1).flatMap { $0.isNull || $0.isUndefined ? nil : $0.toString() }
    return .dictionary(name: value.atIndex(0)?.toString() ?? "", namespace: namespace)
  }

  /// An element with attributes: `[name, attributes, removeAttributes]`.
  static func element(_ value: JSValue) -> SanitizerElementDictionary {
    guard value.isArray, let name = value.atIndex(0) else {
      return SanitizerElementDictionary(name: item(value))
    }
    let attributes = { (position: Int) -> [SanitizerItem]? in
      guard let found = value.atIndex(position), !found.isNull, !found.isUndefined else {
        return nil
      }
      return list(found).map(item)
    }
    return SanitizerElementDictionary(
      name: item(name), attributes: attributes(1), removeAttributes: attributes(2))
  }

  /// The configuration `get()` returns, before the script orders its members.
  static func object(_ configuration: SanitizerDictionary) -> NSDictionary {
    var members: [String: Any] = [:]
    members["elements"] = configuration.elements?.map(object)
    members["removeElements"] = configuration.removeElements?.map(object)
    members["replaceWithChildrenElements"] = configuration.replaceWithChildrenElements?.map(object)
    members["processingInstructions"] = configuration.processingInstructions
    members["removeProcessingInstructions"] = configuration.removeProcessingInstructions
    members["attributes"] = configuration.attributes?.map(object)
    members["removeAttributes"] = configuration.removeAttributes?.map(object)
    members["comments"] = configuration.comments
    members["dataAttributes"] = configuration.dataAttributes
    members["javascriptURLs"] = configuration.javascriptURLs
    return members as NSDictionary
  }

  private static func object(_ element: SanitizerElementDictionary) -> NSDictionary {
    var members = object(element.name) as? [String: Any] ?? [:]
    members["attributes"] = element.attributes?.map(object)
    members["removeAttributes"] = element.removeAttributes?.map(object)
    return members as NSDictionary
  }

  private static func object(_ item: SanitizerItem) -> NSDictionary {
    switch item {
    case .string(let name):
      return ["name": name, "namespace": NSNull()]
    case .dictionary(let name, let namespace):
      return ["name": name, "namespace": namespace.map { $0 as Any } ?? NSNull()]
    }
  }

  private static func target(_ value: JSValue) -> String {
    value.toString() ?? ""
  }

  private static func list(_ value: JSValue) -> [JSValue] {
    guard let length = value.forProperty("length")?.toInt32() else { return [] }
    return (0..<Int(length)).compactMap { value.atIndex($0) }
  }
}
