import Foundation
import JavaScriptCoreEngine
import PageStyle
import ScriptEngineInterface
import Testing

/// The `type` a page's `Blob` and `File` give each of a list of types, read in one
/// JavaScriptCore realm: what an upstream erratum's corrected expectation is checked against.
@MainActor
enum PageBlobTypes {
  /// For each input, the types of `new Blob([], {type})` and `new File([], "noname", {type})`.
  static func types(of inputs: [String]) throws -> [[String]] {
    var messages: [String] = []
    let host = DocumentHost(
      selectors: PageSelectors(), computedStyle: NoPageComputedStyle(),
      encodings: PageEncodings())
    let realm = JavaScriptCoreEngine().makeWindowRealm(
      console: { messages.append($0.text) }, document: host)
    let json = String(decoding: try JSONEncoder().encode(inputs), as: UTF8.self)
    let script = """
      console.log(JSON.stringify(\(json).map((type) => [
        new Blob([], { type }).type, new File([], "noname", { type }).type,
      ])));
      """
    try realm.runClassicScript(ScriptSource(text: script, url: "about:blank"))
    let line = try #require(messages.first)
    return try JSONDecoder().decode([[String]].self, from: Data(line.utf8))
  }
}
