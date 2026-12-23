import JavaScriptCore

/// The global object's names for itself, as `Window` has them: `window`, the global itself
/// or, for an iframe's window, its iframe's `WindowProxy`.
///
/// https://html.spec.whatwg.org/multipage/nav-history-apis.html#the-window-object
enum WindowGlobal {
  static func install(in context: JSContext, window: JSValue) {
    let global: JSValue = context.globalObject
    // `window` is [LegacyUnforgeable] and read-only; `self` and `frames` are [Replaceable].
    define("window", as: window, on: global, isWritable: false)
    define("self", as: window, on: global, isWritable: true)
    define("frames", as: window, on: global, isWritable: true)
  }

  /// The global object's class, named `Window`. A global made with a class has the class's
  /// prototype object under it, and that object, unlike the global, which is an immutable
  /// prototype exotic object, lets `Window.js` put `Window.prototype` under it.
  @MainActor private static let windowClass: JSClassRef = "Window".withCString { name in
    var definition = kJSClassDefinitionEmpty
    definition.className = name
    return JSClassCreate(&definition)
  }

  /// A context whose global is a `Window`, in `group` beside the engine's other realms.
  @MainActor static func makeContext(sharing group: JSContextGroupRef) -> JSContext {
    let reference = JSGlobalContextCreateInGroup(group, windowClass)
    defer { JSGlobalContextRelease(reference) }
    return JSContext(jsGlobalContextRef: reference)
  }

  private static func define(
    _ name: String,
    as value: JSValue,
    on global: JSValue,
    isWritable: Bool
  ) {
    global.defineProperty(
      name as NSString,
      descriptor: [
        JSPropertyDescriptorValueKey: value,
        JSPropertyDescriptorWritableKey: isWritable,
        JSPropertyDescriptorEnumerableKey: true,
        JSPropertyDescriptorConfigurableKey: isWritable,
      ]
    )
  }
}
