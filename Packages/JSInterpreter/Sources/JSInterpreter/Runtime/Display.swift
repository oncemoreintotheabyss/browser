import JSHeap
import JSNumerics

/// How a REPL shows a value: like a console, and without running any user
/// code (no getters, no `toString`).
extension JSRuntime {
  public func display(_ value: JSValue) -> String {
    display(value, depth: 0)
  }

  private func display(_ value: JSValue, depth: Int) -> String {
    if let string = value.string {
      return depth == 0 ? heap.repairedSwiftString(of: string) : quoted(string)
    }
    guard let object = value.object else { return displayPrimitive(value) }
    if heap.isCallable(value) {
      let name = dataString(object, keys.name) ?? ""
      return name.isEmpty ? "[Function (anonymous)]" : "[Function: \(name)]"
    }
    if isError(object) {
      let name = dataString(object, keys.name) ?? "Error"
      let message = dataString(object, keys.message) ?? ""
      return message.isEmpty ? name : "\(name): \(message)"
    }
    if depth > 2 { return heap.isArray(object) ? "[Array]" : "[Object]" }
    return heap.isArray(object) ? displayArray(object, depth) : displayObject(object, depth)
  }

  /// A primitive other than a string.
  private func displayPrimitive(_ value: JSValue) -> String {
    if let number = value.number { return numberToString(number) }
    if value.isUndefined { return "undefined" }
    if value.isNull { return "null" }
    if let boolean = value.boolean { return boolean ? "true" : "false" }
    if let bigInt = value.bigInt { return bigIntToString(heap.value(of: bigInt)) + "n" }
    if let symbol = value.symbol {
      let description = heap.description(of: symbol).map { heap.repairedSwiftString(of: $0) } ?? ""
      return "Symbol(\(description))"
    }
    return "?"
  }

  private func displayArray(_ array: JSObject, _ depth: Int) -> String {
    let length = heap.length(ofArray: array)
    var items: [String] = []
    for index in 0..<min(length, 100) {
      if let property = heap.getOwnProperty(array, .index(index)) {
        items.append(property.value.map { display($0, depth: depth + 1) } ?? "[Getter/Setter]")
      } else {
        items.append("<empty>")
      }
    }
    if length > 100 { items.append("... \(length - 100) more items") }
    return "[" + items.joined(separator: ", ") + "]"
  }

  private func displayObject(_ object: JSObject, _ depth: Int) -> String {
    var items: [String] = []
    for key in heap.ownPropertyKeys(object) {
      guard let property = heap.getOwnProperty(object, key), property.enumerable == true else {
        continue
      }
      let shown = property.value.map { display($0, depth: depth + 1) } ?? "[Getter/Setter]"
      items.append("\(keyText(key)): \(shown)")
    }
    return items.isEmpty ? "{}" : "{ " + items.joined(separator: ", ") + " }"
  }

  private func keyText(_ key: PropertyKey) -> String {
    if let index = key.arrayIndex { return String(index) }
    if let atom = key.atom { return heap.repairedSwiftString(of: atom) }
    if let symbol = key.symbol {
      let description = heap.description(of: symbol).map { heap.repairedSwiftString(of: $0) } ?? ""
      return "[Symbol(\(description))]"
    }
    return "?"
  }

  private func quoted(_ string: JSString) -> String {
    "'" + heap.repairedSwiftString(of: string) + "'"
  }

  /// A string data property found on the object or its prototypes.
  private func dataString(_ object: JSObject, _ key: PropertyKey) -> String? {
    if case .value(let value) = heap.get(object, key), let string = value.string {
      return heap.repairedSwiftString(of: string)
    }
    return nil
  }

  private func isError(_ object: JSObject) -> Bool {
    let errorPrototypes = Set(realms.flatMap { $0.errorPrototypes.values })
    var current = heap.getPrototypeOf(object)
    while let prototype = current {
      if errorPrototypes.contains(prototype) { return true }
      current = heap.getPrototypeOf(prototype)
    }
    return false
  }
}
