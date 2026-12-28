import JSHeap
import JSInterpreter
import Testing

/// An object with [[IsHTMLDDA]] (B.3.6), `document.all`'s quirk: falsy,
/// `typeof` "undefined", and loosely equal to null and undefined, but an
/// object everywhere else.
@Suite struct HTMLDDATests {
  @Test(
    arguments: [
      ("typeof dda", "undefined"),
      ("!dda", "true"),
      ("dda ? 1 : 2", "2"),
      ("dda == undefined", "true"),
      ("null == dda", "true"),
      ("dda != null", "false"),
      ("dda === undefined", "false"),
      ("dda == 0", "false"),
      ("dda ?? 1", "{}"),
      ("dda && 1", "{}"),
      ("Boolean(dda)", "false"),
    ] as [(String, String)])
  func behavesAsUndefinedOnlyWhereTheSpecificationSays(_ source: String, _ expected: String) {
    var runtime = JSRuntime()
    let object = runtime.makePlainObject()
    runtime.heap.markHTMLDDA(object)
    runtime.defineProperty("dda", .object(object), on: runtime.globalObject())
    #expect(evaluate(source, in: &runtime) == expected)
  }
}
