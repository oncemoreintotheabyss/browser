import JSInterpreter
import Testing

/// Keyed collections (ECMA-262 section 24) and weak references (26).
@Suite struct CollectionTests {
  @Test(arguments: [
    ("var m = new Map([[1, 'a'], ['k', 'b']]); m.get(1) + m.get('k') + m.size", "ab2"),
    ("var m = new Map(); m.set(-0, 'z'); m.get(0) + m.has(+0)", "ztrue"),
    ("var m = new Map([[NaN, 1]]); m.get(NaN)", "1"),
    ("var m = new Map([[1, 1], [2, 2]]); m.delete(1); [...m.keys()].join()", "2"),
    (
      "var m = new Map([[1, 1]]); var s = []; m.forEach((v, k) => { s.push(k); if (k < 3) m.set(k + 1, 0) }); s.join()",
      "1,2,3"
    ),
    ("var it = new Map([[1, 2]]).entries(); it.next().value.join()", "1,2"),
    ("Map.groupBy([1, 2, 3], (x) => x % 2).get(1).join()", "1,3"),
    ("new Map().getOrInsert('a', 1) + new Map([['a', 5]]).getOrInsertComputed('a', () => 9)", "6"),
    ("var s = new Set('hello'); s.size + [...s].join('')", "4helo"),
    ("var s = new Set([1, 2]); s.clear(); s.add(3); [...s].join()", "3"),
    ("[...new Set([1, 2, 3]).union(new Set([3, 4]))].join()", "1,2,3,4"),
    ("[...new Set([1, 2, 3]).intersection(new Set([2, 3, 4]))].join()", "2,3"),
    ("[...new Set([1, 2, 3]).difference(new Set([2]))].join()", "1,3"),
    ("[...new Set([1, 2]).symmetricDifference(new Set([2, 3]))].join()", "1,3"),
    (
      "new Set([1]).isSubsetOf(new Set([1, 2])) && new Set([1, 2]).isSupersetOf(new Set([2]))",
      "true"
    ),
    ("new Set([1]).isDisjointFrom(new Set([2]))", "true"),
    ("var k = {}; var w = new WeakMap([[k, 1]]); w.get(k) + w.has({})", "1"),
    ("try { new WeakMap().set(1, 1) } catch (e) { e instanceof TypeError }", "true"),
    ("try { new WeakSet().add(Symbol.for('x')) } catch (e) { e instanceof TypeError }", "true"),
    ("new WeakSet().add(Symbol('local')) instanceof WeakSet", "true"),
    ("var o = {}; new WeakRef(o).deref() === o", "true"),
    ("try { Map() } catch (e) { e instanceof TypeError }", "true"),
    ("Object.prototype.toString.call(new Set().values())", "[object Set Iterator]"),
  ])
  func collections(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  /// union and symmetricDifference copy the Set after reading the other's
  /// keys iterator and its `next`, which may change the Set.
  @Test func unionAndSymmetricDifferenceCopyTheSetOnceTheKeysIteratorIsOpen() {
    let source = """
      function done() { return { done: true } }
      function other(s) {
        var iterator = { get next() { s.add(2); return done } };
        return { size: 0, has() {}, keys() { return iterator } };
      }
      var a = new Set([1]); var b = new Set([1]);
      [...a.union(other(a))].join() + '|' + [...b.symmetricDifference(other(b))].join()
      """
    #expect(evaluate(source) == "1,2|1,2")
  }

  /// difference asks `has` about each value of its copy of the Set, not of
  /// the Set as `has` changes it.
  @Test func differenceVisitsItsCopyOfTheSet() {
    let source = """
      var s = new Set([1, 2]);
      [...s.difference({ size: 9, has(v) { s.clear(); s.add(5); return v === 2 }, keys() {} })]
        .join()
      """
    #expect(evaluate(source) == "1")
  }

  /// A WeakRef keeps its target only until the job that made it ends.
  @Test func aWeakRefLetsItsTargetDieAfterTheJob() {
    var runtime = JSRuntime()
    _ = evaluate(
      "globalThis.w = new WeakRef({}); globalThis.k = new WeakRef(globalThis)", in: &runtime)
    runtime.heap.collectGarbage()
    #expect(
      evaluate("String(w.deref()) + (k.deref() === globalThis)", in: &runtime) == "undefinedtrue")
  }

  /// A FinalizationRegistry's callback gets the held value of a target that
  /// died, when the embedder runs the cleanup.
  @Test func aFinalizationRegistryCleansUpAfterItsTargetDies() {
    var runtime = JSRuntime()
    let setup = """
      globalThis.log = []; globalThis.registry = new FinalizationRegistry((held) => log.push(held));
      registry.register({}, 'gone'); globalThis.kept = {}; registry.register(kept, 'kept')
      """
    _ = evaluate(setup, in: &runtime)
    runtime.heap.collectGarbage()
    runtime.runFinalizationCleanup()
    #expect(evaluate("log.join()", in: &runtime) == "gone")
  }

  /// A WeakMap's value lives only as long as its key.
  @Test func aWeakMapDropsEntriesWhoseKeysDied() {
    var runtime = JSRuntime()
    _ = evaluate(
      "globalThis.m = new WeakMap(); globalThis.k = {}; m.set(k, 1); m.set({}, 2)", in: &runtime)
    runtime.heap.collectGarbage()
    #expect(evaluate("m.get(k)", in: &runtime) == "1")
  }
}
