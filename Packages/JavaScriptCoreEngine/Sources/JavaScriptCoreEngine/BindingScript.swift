import Foundation
import JavaScriptCore

/// One of the scripts in `Bindings/`: a function every realm calls with its native functions
/// and what its binding scripts share. Its source is read from the bundle and turned into a
/// JavaScriptCore string once, since every page, iframe, and popup window makes a realm.
@MainActor
struct BindingScript {
  /// Every binding script, in the order they run, read when the first realm is made.
  static let all = DOMBindings.scripts.map { BindingScript(named: $0) }

  /// Never released: the scripts last as long as the process.
  private let source: JSStringRef
  private let url: JSStringRef

  private init(named name: String) {
    let bundle = Bundle.module
    guard
      let file = bundle.url(forResource: name, withExtension: "js", subdirectory: "Bindings"),
      let text = try? String(contentsOf: file, encoding: .utf8)
    else { preconditionFailure("No binding script \(name).js") }
    source = JSStringCreateWithCFString(text as CFString)
    url = JSStringCreateWithCFString(file.absoluteString as CFString)
  }

  /// Calls the script's function in `context`.
  func run(in context: JSContext, withArguments arguments: [JSValue]) {
    let function = JSEvaluateScript(context.jsGlobalContextRef, source, nil, url, 1, nil)
    _ = JSValue(jsValueRef: function, in: context)?.call(withArguments: arguments)
  }
}
