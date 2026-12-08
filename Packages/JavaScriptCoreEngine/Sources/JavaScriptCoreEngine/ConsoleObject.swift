import JavaScriptCore
import ScriptEngineInterface

/// The `console` namespace: the methods that print go to the realm's sink; the rest exist
/// and do nothing, so a page that calls them does not stop with a `TypeError`.
///
/// https://console.spec.whatwg.org/#console-namespace
enum ConsoleObject {
  /// Methods that print their arguments, by the level they print at.
  static let printers: [(name: String, level: ConsoleLevel)] = [
    ("debug", .debug),
    ("dir", .log),
    ("dirxml", .log),
    ("error", .error),
    ("group", .log),
    ("groupCollapsed", .log),
    ("info", .info),
    ("log", .log),
    ("table", .log),
    ("trace", .log),
    ("warn", .warn),
  ]

  /// Methods that keep state this console does not have yet: counters, timers, groups.
  static let ignored = ["clear", "count", "countReset", "groupEnd", "time", "timeEnd", "timeLog"]

  @MainActor
  static func install(in context: JSContext, sink: @escaping ConsoleSink) {
    guard let console = JSValue(newObjectIn: context) else { return }
    for (name, level) in printers {
      let print: @convention(block) () -> Void = {
        let text = ConsoleFormatter.text(of: JSContext.currentArguments() ?? [])
        MainActor.assumeIsolated { sink(ConsoleMessage(level: level, text: text)) }
      }
      console.setObject(print, forKeyedSubscript: name as NSString)
    }
    let assert: @convention(block) () -> Void = {
      guard let text = assertionText(of: JSContext.currentArguments() ?? []) else { return }
      MainActor.assumeIsolated { sink(ConsoleMessage(level: .error, text: text)) }
    }
    console.setObject(assert, forKeyedSubscript: "assert" as NSString)
    let nothing: @convention(block) () -> Void = {}
    for name in ignored {
      console.setObject(nothing, forKeyedSubscript: name as NSString)
    }
    context.globalObject.setObject(console, forKeyedSubscript: "console" as NSString)
  }

  /// What `console.assert(condition, ...data)` prints: nothing when the condition holds.
  ///
  /// https://console.spec.whatwg.org/#assert
  static func assertionText(of arguments: [Any]) -> String? {
    let condition = (arguments.first as? JSValue)?.toBool() ?? false
    guard !condition else { return nil }
    let data = ConsoleFormatter.text(of: Array(arguments.dropFirst()))
    return data.isEmpty ? "Assertion failed" : "Assertion failed: \(data)"
  }
}

/// The text a console method prints: its arguments converted to strings and joined by
/// spaces. Format specifiers (`%s`, `%o`) are not applied yet.
enum ConsoleFormatter {
  static func text(of arguments: [Any]) -> String {
    arguments.compactMap { ($0 as? JSValue)?.toString() }.joined(separator: " ")
  }
}
