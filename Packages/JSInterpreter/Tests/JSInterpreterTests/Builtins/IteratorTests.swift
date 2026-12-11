import JSInterpreter
import Testing

/// Iterator objects and the iterator helpers (ECMA-262 section 27.1).
@Suite struct IteratorTests {
  @Test(arguments: [
    ("try { Iterator() } catch (e) { e instanceof TypeError }", "true"),
    ("try { new Iterator() } catch (e) { e instanceof TypeError }", "true"),
    ("class I extends Iterator {}; new I() instanceof Iterator", "true"),
    ("[].keys() instanceof Iterator", "true"),
    ("Iterator.prototype.constructor === Iterator", "true"),
    ("Iterator.prototype[Symbol.toStringTag]", "Iterator"),
    ("var o = Object.create(Iterator.prototype); o.constructor = 1; o.constructor", "1"),
    ("try { Iterator.prototype.constructor = 1 } catch (e) { e instanceof TypeError }", "true"),
  ])
  func constructor(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("[...Iterator.from('ab')].join()", "a,b"),
    ("var it = [1].values(); Iterator.from(it) === it", "true"),
    (
      "var n = 0; [...Iterator.from({ next() { return { done: n++ > 1, value: n } } })].join()",
      "1,2"
    ),
    ("Iterator.from({ next() {} }).return().done", "true"),
    ("try { Iterator.from(5) } catch (e) { e instanceof TypeError }", "true"),
  ])
  func from(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
