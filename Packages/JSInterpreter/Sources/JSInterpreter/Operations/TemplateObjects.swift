import JSBytecode
import JSHeap

/// The template objects of tagged templates.
extension JSRuntime {
  /// GetTemplateObject ( templateLiteral ): the site's frozen array of
  /// cooked strings with its frozen `raw` array, made the first time the
  /// site runs and the same object every time after.
  ///
  /// ECMA-262 section 13.2.8.4: <https://tc39.es/ecma262/#sec-gettemplateobject>
  mutating func templateObject(_ site: UInt32, _ state: ExecutionState) throws(JSThrow)
    -> JSObject
  {
    let code = codes[state.codeID]
    if let existing = code.templateObjects[site] { return existing }
    let strings = code.block.templates[Int(site)]
    var cooked: [JSValue] = []
    for piece in strings.cooked {
      cooked.append(piece.map { .string(heap.makeString($0)) } ?? .undefined)
    }
    var raw: [JSValue] = []
    for piece in strings.raw { raw.append(.string(heap.makeString(piece))) }
    let prototype = realm(state).arrayPrototype
    let template = try makeArray(cooked, prototype: prototype)
    let rawObject = try makeArray(raw, prototype: prototype)
    _ = try setIntegrityLevel(rawObject, frozen: true)
    try definePropertyOrThrow(
      template, heap.propertyKey("raw"),
      .data(.object(rawObject), writable: false, enumerable: false, configurable: false))
    _ = try setIntegrityLevel(template, frozen: true)
    _ = heap.makePersistentRoot(.object(template))
    code.templateObjects[site] = template
    return template
  }
}
