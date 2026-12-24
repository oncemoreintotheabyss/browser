import DOM
import Foundation
import Selectors
import SelectorsTestSupport
import Testing

/// How long matching takes: a few hundred selectors against every element of
/// a large `DOMTree`, through `DOMSelectorTree`, as the Style package will
/// do it. Not part of the default test run: `script/benchmark` runs it in a
/// release build. See AGENT.md, "Benchmark".
///
/// It measures two ways of finding the rules that match each element: trying
/// every selector, and trying only those whose ``SelectorBucketKey`` the
/// element satisfies. Both must find the same matches.
@Suite(.enabled(if: BenchmarkPage.requestedElementCount != nil))
struct MatchingBenchmark {
  struct Fixture: Decodable {
    var patterns: [String]
    var selectors: [String]
  }

  @Test
  func matchingSelectorsAgainstALargeTree() throws {
    let page = BenchmarkPage(elementCount: BenchmarkPage.requestedElementCount ?? 0)
    let selectors = try Self.selectors()
    let matcher = SelectorMatcher(tree: DOMSelectorTree(tree: page.tree))
    let buckets = RuleBuckets(selectors: selectors)
    print("\(page.elements.count) elements, \(selectors.count) selectors")

    var everyMatchCount = 0
    let every = Self.bestTime {
      everyMatchCount = 0
      for element in page.elements {
        for selector in selectors where matcher.matches(selector, element) {
          everyMatchCount += 1
        }
      }
    }
    Self.report("every selector", every, pairs: page.elements.count * selectors.count)

    var bucketedMatchCount = 0
    var tried = 0
    let bucketed = Self.bestTime {
      bucketedMatchCount = 0
      tried = 0
      for element in page.elements {
        buckets.forEachCandidate(for: element, in: page.tree) { selector in
          tried += 1
          if matcher.matches(selector, element) {
            bucketedMatchCount += 1
          }
        }
      }
    }
    Self.report("bucketed", bucketed, pairs: tried)
    print("\(everyMatchCount) matches")
    #expect(bucketedMatchCount == everyMatchCount)
  }

  /// The benchmark's selectors: each pattern of the fixture once per class
  /// of the page, and the fixture's other selectors.
  private static func selectors() throws -> [ComplexSelector] {
    let fixture = try Fixtures.decode(Fixture.self, from: "selectors", in: "Benchmark")
    var texts = fixture.selectors
    for pattern in fixture.patterns {
      for number in 0..<BenchmarkPage.classCount {
        let next = (number + 1) % BenchmarkPage.classCount
        texts.append(
          pattern
            .replacingOccurrences(of: "{n}", with: String(number))
            .replacingOccurrences(of: "{m}", with: String(next))
        )
      }
    }
    let parser = SelectorParser()
    return try texts.flatMap { try #require(parser.parseSelectorList($0), "\($0)").selectors }
  }

  /// The shortest of five runs of `work`, in seconds.
  private static func bestTime(_ work: () -> Void) -> Double {
    let clock = ContinuousClock()
    let times = (0..<5).map { _ in clock.measure(work) }
    let best = times.min() ?? .zero
    return Double(best.components.seconds) + Double(best.components.attoseconds) / 1e18
  }

  private static func report(_ name: String, _ seconds: Double, pairs: Int) {
    let milliseconds = String(format: "%.1f", seconds * 1000)
    let nanosecondsPerPair = String(format: "%.1f", seconds * 1e9 / Double(max(pairs, 1)))
    print("\(name): \(milliseconds) ms, \(pairs) pairs tried, \(nanosecondsPerPair) ns per pair")
  }
}

/// Selectors filed under what their subject must have, the way a style
/// engine's rule hash is: by ID, else by one class, else by local name, else
/// in a list that every element is tried against.
struct RuleBuckets {
  private var byID: [String: [ComplexSelector]] = [:]
  private var byClass: [String: [ComplexSelector]] = [:]
  private var byLocalName: [String: [ComplexSelector]] = [:]
  private var others: [ComplexSelector] = []

  init(selectors: [ComplexSelector]) {
    for selector in selectors {
      let key = selector.bucketKey
      if let id = key.id {
        byID[id, default: []].append(selector)
      } else if let name = key.classes.first {
        byClass[name, default: []].append(selector)
      } else if let name = key.localName {
        byLocalName[name.asciiLowercaseName, default: []].append(selector)
      } else {
        others.append(selector)
      }
    }
  }

  /// Calls `body` with every selector the element could match.
  func forEachCandidate(
    for element: NodeID,
    in tree: DOMTree,
    _ body: (ComplexSelector) -> Void
  ) {
    if let id = tree.id(of: element) {
      byID[id]?.forEach(body)
    }
    for name in tree.classNames(of: element) {
      byClass[name]?.forEach(body)
    }
    if let name = tree.localName(of: element) {
      byLocalName[name]?.forEach(body)
    }
    others.forEach(body)
  }
}
