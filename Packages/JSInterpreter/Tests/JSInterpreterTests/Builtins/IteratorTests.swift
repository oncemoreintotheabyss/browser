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
    ("var n = 0; Iterator.from({ next() {}, return() { n++ } })[Symbol.dispose](); n", "1"),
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
    ("[...Iterator.concat([1, 2], new Set([3]), new String('ab'))].join()", "1,2,3,a,b"),
    ("try { Iterator.concat('ab') } catch (e) { e instanceof TypeError }", "true"),
    ("JSON.stringify([...Iterator.zip([[1, 2], [3]])])", "[[1,3]]"),
    (
      "JSON.stringify([...Iterator.zip([[1, 2], [3]], { mode: 'longest', padding: [0, 9] })])",
      "[[1,3],[2,9]]"
    ),
    (
      "try { [...Iterator.zip([[1, 2], [3]], { mode: 'strict' })] } catch (e) { e.name }",
      "TypeError"
    ),
    (
      "JSON.stringify([...Iterator.zipKeyed({ a: [1, 2], b: [3, 4] })])",
      "[{\"a\":1,\"b\":3},{\"a\":2,\"b\":4}]"
    ),
    ("try { Iterator.from(5) } catch (e) { e instanceof TypeError }", "true"),
  ])
  func from(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("[...[1, 2, 3].values().map((x, i) => x * 10 + i)].join()", "10,21,32"),
    ("[...[1, 2, 3, 4].values().filter((x) => x % 2)].join()", "1,3"),
    ("[...[1, 2, 3].values().take(2)].join()", "1,2"),
    ("[...[1, 2, 3].values().drop(1)].join()", "2,3"),
    ("[...[1, 2].values().flatMap((x) => [x, x])].join()", "1,1,2,2"),
    ("JSON.stringify([...[1, 2, 3].values().chunks(2)])", "[[1,2],[3]]"),
    ("JSON.stringify([...[1, 2, 3].values().windows(2)])", "[[1,2],[2,3]]"),
    ("JSON.stringify([...[1].values().windows(2, 'allow-partial')])", "[[1]]"),
    ("try { [].values().chunks(0) } catch (e) { e instanceof RangeError }", "true"),
    ("Object.prototype.toString.call([].values().map(String))", "[object Iterator Helper]"),
    ("try { [].values().take(-1) } catch (e) { e instanceof RangeError }", "true"),
    (
      "var log = []; var it = { next() { return { value: 1 } }, return() { log.push('r'); return {} } };"
        + " var h = Iterator.prototype.map.call(it, String); h.next(); h.return(); h.return(); log.join()",
      "r"
    ),
    (
      "var h = [1].values().map(() => h.next()); try { h.next() } catch (e) { e instanceof TypeError }",
      "true"
    ),
  ])
  func helpers(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("[1, 2, 3].values().toArray().join()", "1,2,3"),
    ("[1, 2, 3].values().reduce((a, b) => a + b)", "6"),
    ("[1, 2, 3].values().reduce((a, b, i) => a + i, 10)", "13"),
    ("try { [].values().reduce((a, b) => a) } catch (e) { e instanceof TypeError }", "true"),
    ("var s = 0; [1, 2].values().forEach((x, i) => { s += x * 10 + i }); s", "31"),
    ("[1, 2, 3].values().some((x) => x > 2) + ',' + [1].values().some((x) => x > 2)", "true,false"),
    ("[1, 2, 3].values().every((x) => x > 0) + ',' + [0].values().every((x) => x)", "true,false"),
    ("[1, 2, 3].values().find((x) => x > 1)", "2"),
    ("[1, NaN].values().includes(NaN) + ',' + [1, 2].values().includes(1, 1)", "true,false"),
    ("try { [].values().includes(1, 0.5) } catch (e) { e instanceof TypeError }", "true"),
    ("['a', null, 1].values().join() + '|' + ['a', 'b'].values().join('-')", "a,,1|a-b"),
    (
      "var closed = 0; var it = Iterator.from({ next() { return { value: 1 } }, return() { closed++; return {} } });"
        + " it.find((x) => x) + closed",
      "2"
    ),
  ])
  func reductions(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
