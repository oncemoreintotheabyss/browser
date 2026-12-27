import Testing

struct ImplementedBuiltinsTests {
  func implemented(_ titles: [String]) throws -> Set<String> {
    try ImplementedBuiltins().ids(of: titles.compactMap { BuiltinPath(title: $0) })
  }

  @Test func findsWhatTheRealmHas() throws {
    let titles = [
      "Array.prototype.map ( callback [ , thisArg ] )", "get RegExp.prototype.flags",
      "get RegExp [ %Symbol.species% ]", "%TypedArray%.prototype.set ( source [ , offset ] )",
      "NativeError.prototype.message", "parseInt ( string, radix )", "Math.PI", "globalThis",
      "GeneratorFunction.prototype.prototype", "%ThrowTypeError%",
    ]
    #expect(try implemented(titles) == Set(titles.compactMap { BuiltinPath(title: $0)?.id }))
  }

  @Test func doesNotFindWhatItLacks() throws {
    let titles = [
      "Array.prototype.noSuchMethod ( )", "set RegExp.prototype.flags", "noSuchGlobal ( )",
      "%NoSuchIntrinsic%.next ( )", "%ForInIteratorPrototype%.next ( )",
      "Array.noSuchObject.prototype.map ( )",
    ]
    #expect(try implemented(titles) == [])
  }
}
