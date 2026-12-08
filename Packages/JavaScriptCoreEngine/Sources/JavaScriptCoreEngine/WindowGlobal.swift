import JavaScriptCore

/// The global object's names for itself, as `Window` has them.
///
/// https://html.spec.whatwg.org/multipage/nav-history-apis.html#the-window-object
enum WindowGlobal {
  static func install(in context: JSContext) {
    let global: JSValue = context.globalObject
    // `window` is [LegacyUnforgeable] and read-only; `self` and `frames` are [Replaceable].
    define("window", as: global, on: global, isWritable: false)
    define("self", as: global, on: global, isWritable: true)
    define("frames", as: global, on: global, isWritable: true)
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
