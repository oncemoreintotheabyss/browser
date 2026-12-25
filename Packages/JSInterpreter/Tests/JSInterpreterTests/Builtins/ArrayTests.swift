import JSInterpreter
import Testing

/// Array objects (ECMA-262 section 23.1).
@Suite struct ArrayTests {
  /// Array.prototype.push (23.1.3.23) on an array-like past the largest array
  /// index uses a string key (ToString of the index), not a wrapped index.
  @Test func pushPastTheLargestArrayIndexUsesAStringKey() {
    let source = """
      const o = { length: 4294967295 }; Array.prototype.push.call(o, 'x'); o['4294967295'] + o.length
      """
    #expect(evaluate(source) == "x4294967296")
  }

  /// A built-in looping over a huge array-like stops at the step limit, the
  /// way a script's own loop does.
  @Test func joinOfAHugeArrayLikeStopsAtTheStepLimit() {
    var runtime = JSRuntime()
    runtime.stepLimit = 10_000
    let result = evaluate("Array.prototype.join.call({ length: 1e15 })", in: &runtime)
    #expect(result.hasPrefix("Uncaught"))
  }

  @Test(arguments: [
    ("Array.from('ab').join() + Array.from({ length: 2 }, (_, i) => i * 2).join()", "a,b0,2"),
    (
      "var n = 0; Array.from({ get [Symbol.iterator]() { n++; return [][Symbol.iterator]; } }); n",
      "1"
    ),
    ("Array.of(7).length + Array(3).length", "4"),
    ("[1, [2, [3, [4]]]].flat(Infinity).join()", "1,2,3,4"),
    ("[1, 2].flatMap((x) => [x, x * 10]).join()", "1,10,2,20"),
    ("[1, 2, 3].concat([4], 5).join()", "1,2,3,4,5"),
    (
      "[3, 1, 10, 2].sort().join() + '|' + [3, 1, 10, 2].sort((a, b) => a - b).join()",
      "1,10,2,3|1,2,3,10"
    ),
    (
      "var a = [1, 2, 3, 4, 5]; var r = a.splice(1, 2, 'x'); a.join() + '|' + r.join()",
      "1,x,4,5|2,3"
    ),
    ("[1, 2, 3].reduce((s, x) => s + x) + [1, 2, 3].reduceRight((s, x) => s + x, '')", "6321"),
    ("[1, 2, 3].findLast((x) => x < 3) + [1, 2, 3].findIndex((x) => x > 1)", "3"),
    ("[NaN].includes(NaN) && [NaN].indexOf(NaN) === -1", "true"),
    ("[1, 2, 3, 4, 5].copyWithin(0, 3).join()", "4,5,3,4,5"),
    ("Array(3).fill(0).join() + [1, 2, 3].reverse().join()", "0,0,03,2,1"),
    ("var a = [1, 2]; a.unshift(0); a.shift() + a.pop() + a.length", "3"),
    ("[...[1, 2].entries()].join('|') + [...['a'].keys()].join()", "0,1|1,20"),
    (
      "[1, 2, 3].toReversed().join() + [3, 1].toSorted().join() + [1, 2].with(0, 9).join()",
      "3,2,11,39,2"
    ),
    ("[1, 2, 3].toSpliced(1, 1, 'a', 'b').join()", "1,a,b,3"),
    ("[1, 2, 3].at(-1) + [1, 2, 3].slice(-2).join()", "32,3"),
    ("class A extends Array {} new A(1, 2).map((x) => x) instanceof A", "true"),
    ("Object.prototype.toString.call([].values())", "[object Array Iterator]"),
    ("Array.prototype[Symbol.unscopables].flat", "true"),
  ])
  func arrays(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
