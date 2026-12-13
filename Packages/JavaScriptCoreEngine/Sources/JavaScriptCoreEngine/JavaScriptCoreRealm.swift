import JavaScriptCore
import ScriptEngineInterface

/// One `JSContext`, set up as a window's realm: `window` and `self` name the global object,
/// and `console` writes to the realm's sink.
@MainActor
final class JavaScriptCoreRealm: ScriptRealm {
  let context: JSContext

  /// The page whose document the realm's scripts see, if any.
  let document: DocumentHost?

  init(virtualMachine: JSVirtualMachine, console: @escaping ConsoleSink, document: DocumentHost?) {
    context = JSContext(virtualMachine: virtualMachine)
    self.document = document
    WindowGlobal.install(in: context)
    ConsoleObject.install(in: context, sink: console)
  }

  /// Evaluates through the C API, the only one that takes the line the source starts on, so
  /// an inline script's errors give lines of the document.
  func runClassicScript(_ script: ScriptSource) throws(ScriptError) {
    let text = JSStringCreateWithCFString(script.text as CFString)
    let url = JSStringCreateWithCFString(script.url as CFString)
    defer {
      JSStringRelease(text)
      JSStringRelease(url)
    }
    var exception: JSValueRef?
    _ = JSEvaluateScript(
      context.jsGlobalContextRef, text, nil, url, Int32(clamping: script.startLine), &exception)
    guard let exception, let value = JSValue(jsValueRef: exception, in: context) else { return }
    throw ScriptError(exception: value)
  }
}

extension ScriptError {
  /// An uncaught exception as plain data. JavaScriptCore puts `line`, `column`, and
  /// `sourceURL` on the error objects it throws; a thrown value that is not an error has
  /// only its string.
  init(exception: JSValue) {
    self.init(
      message: exception.toString() ?? "",
      url: Self.string(exception, "sourceURL"),
      line: Self.integer(exception, "line"),
      column: Self.integer(exception, "column")
    )
  }

  private static func string(_ exception: JSValue, _ name: String) -> String? {
    guard exception.isObject, let value = exception.forProperty(name), value.isString else {
      return nil
    }
    return value.toString()
  }

  private static func integer(_ exception: JSValue, _ name: String) -> Int? {
    guard exception.isObject, let value = exception.forProperty(name), value.isNumber else {
      return nil
    }
    return Int(value.toInt32())
  }
}
