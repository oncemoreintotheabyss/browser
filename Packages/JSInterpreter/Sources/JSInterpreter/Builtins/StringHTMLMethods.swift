import JSHeap

/// Annex B's String.prototype HTML methods, which wrap the string in an
/// element (ECMA-262 section B.2.2.2 to B.2.2.14).
extension JSRuntime {
  mutating func installStringHTMLMethods(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "anchor", 1, context, Self.createHTML("a", attribute: "name"))
    defineMethod(prototype, "big", 0, context, Self.createHTML("big"))
    defineMethod(prototype, "blink", 0, context, Self.createHTML("blink"))
    defineMethod(prototype, "bold", 0, context, Self.createHTML("b"))
    defineMethod(prototype, "fixed", 0, context, Self.createHTML("tt"))
    defineMethod(prototype, "fontcolor", 1, context, Self.createHTML("font", attribute: "color"))
    defineMethod(prototype, "fontsize", 1, context, Self.createHTML("font", attribute: "size"))
    defineMethod(prototype, "italics", 0, context, Self.createHTML("i"))
    defineMethod(prototype, "link", 1, context, Self.createHTML("a", attribute: "href"))
    defineMethod(prototype, "small", 0, context, Self.createHTML("small"))
    defineMethod(prototype, "strike", 0, context, Self.createHTML("strike"))
    defineMethod(prototype, "sub", 0, context, Self.createHTML("sub"))
    defineMethod(prototype, "sup", 0, context, Self.createHTML("sup"))
  }

  /// CreateHTML ( string, tag, attribute, value ): `<tag attribute="value">string</tag>`,
  /// with each `"` in the value as `&quot;`; without an attribute, `<tag>string</tag>`.
  ///
  /// ECMA-262 section B.2.2.2.1: <https://tc39.es/ecma262/#sec-createhtml>
  static func createHTML(_ tag: String, attribute: String? = nil) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let string = try runtime.thisStringUnits(call, "String.prototype method for <\(tag)>")
      var result = Array("<\(tag)".utf16)
      if let attribute {
        let value = try runtime.stringUnits(runtime.argument(call, 0))
        let escapedValue = value.flatMap { unit in unit == 0x22 ? Array("&quot;".utf16) : [unit] }
        result += Array(" \(attribute)=\"".utf16) + escapedValue + [0x22]
      }
      result += [0x3E] + string + Array("</\(tag)>".utf16)
      return runtime.stringValue(result)
    }
  }
}
