import Testing

struct BuiltinPathTests {
  @Test func readsAPropertyPathAndDropsTheParameters() throws {
    let path = try #require(BuiltinPath(title: "Array.prototype.map ( callback [ , thisArg ] )"))
    #expect(path.root == "Array")
    #expect(path.keys == ["prototype", "map"])
    #expect(path.accessor == nil)
    #expect(path.id == "Array.prototype.map")
  }

  @Test func readsAnAccessor() throws {
    let path = try #require(BuiltinPath(title: "get RegExp.prototype.flags"))
    #expect(path.accessor == .get)
    #expect(path.keys == ["prototype", "flags"])
    #expect(path.id == "get RegExp.prototype.flags")
    #expect(BuiltinPath(title: "set Object.prototype.__proto__")?.accessor == .set)
  }

  @Test func readsASymbolKey() throws {
    let path = try #require(BuiltinPath(title: "get RegExp [ %Symbol.species% ]"))
    #expect(path.root == "RegExp")
    #expect(path.keys == ["%Symbol.species%"])
    #expect(path.id == "get RegExp [ %Symbol.species% ]")
    let iterator = try #require(BuiltinPath(title: "Array.prototype [ %Symbol.iterator% ] ( )"))
    #expect(iterator.keys == ["prototype", "%Symbol.iterator%"])
  }

  @Test func readsAnIntrinsicRoot() throws {
    let title = "%TypedArray%.prototype.set ( source [ , offset ] )"
    let path = try #require(BuiltinPath(title: title))
    #expect(path.root == "%TypedArray%")
    #expect(path.keys == ["prototype", "set"])
  }

  @Test func readsAPlaceholderRootAsItsName() throws {
    #expect(BuiltinPath(title: "_NativeError_ ( message [ , options ] )")?.id == "NativeError")
    #expect(BuiltinPath(title: "NativeError.prototype.message")?.root == "NativeError")
  }

  @Test func readsARootAlone() throws {
    let path = try #require(BuiltinPath(title: "parseInt ( string, radix )"))
    #expect(path.root == "parseInt")
    #expect(path.keys.isEmpty)
  }

  @Test func rejectsWhatIsNotAPropertyPath() {
    for title in [
      "Properties of the Array Prototype Object", "Number::add ( x, y )",
      "[[Call]] ( thisArgument, argumentsList )",
      "ForIn/OfHeadEvaluation ( uninitializedBoundNames, expr, iterationKind )", "",
      "Array.prototype.", "Array [ Symbol.iterator ]",
    ] {
      #expect(BuiltinPath(title: title) == nil, "\(title)")
    }
  }
}
