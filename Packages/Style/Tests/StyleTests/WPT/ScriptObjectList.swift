/// Reads `var name = [ { key: 'text', key: `text` }, ... ];` from a
/// script: an array of objects whose values are strings, the way several
/// web-platform-tests files keep their cases as data.
enum ScriptObjectList {
  struct Failure: Error {
    var message: String
  }

  /// The objects of the array assigned to `name`, each as its keys and
  /// string values.
  static func read(_ name: String, in script: String) throws -> [[String: String]] {
    let tokens = try TestScriptTokenizer.tokens(script)
    guard
      let start = tokens.indices.first(where: {
        tokens[$0] == .name(name) && $0 + 2 < tokens.count
          && tokens[$0 + 1] == .punctuation("=") && tokens[$0 + 2] == .punctuation("[")
      })
    else { throw Failure(message: "no array named \(name)") }
    var position = start + 3
    var objects: [[String: String]] = []
    while position < tokens.count, tokens[position] != .punctuation("]") {
      guard tokens[position] == .punctuation("{") else {
        throw Failure(message: "expected an object")
      }
      position += 1
      var object: [String: String] = [:]
      while position + 2 < tokens.count, tokens[position] != .punctuation("}") {
        guard case .name(let key) = tokens[position], tokens[position + 1] == .punctuation(":"),
          let value = text(tokens[position + 2])
        else { throw Failure(message: "expected key: string") }
        object[key] = value
        position += 3
        if tokens[position] == .punctuation(",") { position += 1 }
      }
      position += 1
      objects.append(object)
      if position < tokens.count, tokens[position] == .punctuation(",") { position += 1 }
    }
    return objects
  }

  private static func text(_ token: TestScriptToken) -> String? {
    switch token {
    case .string(let text): return text
    case .template(let parts):
      var text = ""
      for part in parts {
        guard case .text(let piece) = part else { return nil }
        text += piece
      }
      return text
    default: return nil
    }
  }
}
