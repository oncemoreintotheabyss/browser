import Foundation

/// A built-in a specification defines, and the section whose gap list names it when it is
/// missing.
struct BuiltinFeature: Equatable {
  var path: BuiltinPath
  /// The title of the section that holds it, at the depth asked for, as a file name:
  /// `array-objects`.
  var module: String
}

/// An ecmarkup biblio, the index of a specification's clauses that TC39 publishes with each
/// build of ECMA-262 and ECMA-402 (`@tc39/ecma262-biblio`, `@tc39/ecma402-biblio`).
///
/// A built-in is a clause whose title is a property path (`Array.prototype.map ( ... )`,
/// `get RegExp.prototype.flags`, `Math.PI`), or a `built-in function` entry, which names the
/// functions on the global object too (`parseInt`). A clause titled by a name alone is a
/// built-in only under "Value Properties of the Global Object" (`globalThis`): elsewhere it is an
/// abstract operation.
struct ECMAScriptBiblio {
  var file: URL

  private static let globalValueProperties = "Value Properties of the Global Object"

  /// Every built-in, once, sorted by its path. Its module is the section `moduleDepth` levels
  /// down that holds it: 2 for ECMA-262 (`23.1 Array Objects`), 1 for ECMA-402
  /// (`10 Collator Objects`).
  func builtins(moduleDepth: Int) throws -> [BuiltinFeature] {
    let entries = try JSONDecoder().decode(Biblio.self, from: Data(contentsOf: file)).entries
    let clauses = entries.filter { $0.type == "clause" }
    let titles = Dictionary(
      clauses.compactMap { clause in clause.number.map { ($0, clause.title ?? "") } }
    ) { first, _ in first }
    let numbers = Dictionary(
      clauses.compactMap { clause in clause.id.flatMap { id in clause.number.map { (id, $0) } } }
    ) { first, _ in first }
    var features: [String: BuiltinFeature] = [:]
    for entry in entries {
      guard let (title, number) = Self.titleAndNumber(of: entry, numbers: numbers),
        let path = BuiltinPath(title: title), features[path.id] == nil
      else { continue }
      let isFunction = entry.type == "built-in function"
      guard
        isFunction || !path.keys.isEmpty
          || titles[Self.parent(of: number)] == Self.globalValueProperties
      else { continue }
      features[path.id] = BuiltinFeature(
        path: path, module: Self.module(of: number, depth: moduleDepth, titles: titles))
    }
    return features.values.sorted { $0.path.id < $1.path.id }
  }

  private static func titleAndNumber(of entry: BiblioEntry, numbers: [String: String]) -> (
    String, String
  )? {
    switch entry.type {
    case "built-in function":
      guard let name = entry.name, let number = entry.clause.flatMap({ numbers[$0] }) else {
        return nil
      }
      return (name, number)
    case "clause":
      guard let title = entry.title, let number = entry.number else { return nil }
      return (title, number)
    default:
      return nil
    }
  }

  private static func parent(of number: String) -> String {
    number.split(separator: ".").dropLast().joined(separator: ".")
  }

  private static func module(of number: String, depth: Int, titles: [String: String]) -> String {
    let section = number.split(separator: ".").prefix(depth).joined(separator: ".")
    let title = titles[section] ?? section
    let words = title.lowercased().split { !($0.isLetter || $0.isNumber) }
    return words.joined(separator: "-")
  }
}

private struct Biblio: Decodable {
  var entries: [BiblioEntry]
}
