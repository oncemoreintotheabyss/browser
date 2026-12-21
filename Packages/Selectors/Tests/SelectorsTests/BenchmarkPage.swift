import DOM
import Foundation
import Infra

/// A page-shaped `DOMTree` for the matching benchmark: a header, a
/// navigation list, and a main part of sections holding articles holding
/// headings, paragraphs, lists, and links, with classes and attributes
/// spread over them by a fixed pseudo-random sequence, so that every run
/// builds the same tree.
struct BenchmarkPage {
  /// How many distinct classes the page uses: `c0` up to this.
  static let classCount = 50

  /// The number of elements the benchmark builds, from the environment
  /// variable `script/benchmark` sets, or `nil` when the benchmark is not
  /// asked for. Kept here, not on `MatchingBenchmark`, because its `@Suite`
  /// trait cannot refer to its own type.
  static let requestedElementCount = ProcessInfo.processInfo.environment["SELECTORS_BENCHMARK"]
    .map { Int($0) ?? 20_000 }

  var tree = DOMTree()
  private(set) var elements: [NodeID] = []
  private var document: NodeID
  private var seed: UInt64 = 0x2545_F491_4F6C_DD1D

  /// Builds a page with at least `elementCount` elements.
  init(elementCount: Int) {
    document = tree.createDocument(language: .html)
    let html = append("html", to: document)
    _ = append("head", to: html)
    let body = append("body", to: html)
    let header = append("header", to: body)
    _ = append("h1", to: header)
    let list = append("ul", to: append("nav", to: header), classes: 1)
    for _ in 0..<8 {
      _ = append("a", to: append("li", to: list, classes: 1), classes: 1)
    }
    let main = append("main", to: body)
    while elements.count < elementCount {
      appendSection(to: main)
    }
    _ = append("footer", to: body)
  }

  private mutating func appendSection(to parent: NodeID) {
    let section = append("section", to: parent, classes: 1)
    _ = append("h2", to: section)
    for _ in 0..<(2 + random(4)) {
      let article = append("article", to: section, classes: 2)
      _ = append("h3", to: article, classes: 1)
      for _ in 0..<(1 + random(4)) {
        let paragraph = append("p", to: article, classes: random(3))
        for _ in 0..<random(3) {
          _ = append(random(2) == 0 ? "span" : "a", to: paragraph, classes: random(2))
        }
      }
      if random(3) == 0 {
        let list = append("ul", to: article, classes: 1)
        for _ in 0..<(2 + random(5)) {
          _ = append("li", to: list, classes: random(3))
        }
      }
    }
  }

  /// Appends an element with `classes` classes drawn from the pool, and
  /// now and then an ID, a `data-kind`, or, for a link, an `href`.
  private mutating func append(_ name: String, to parent: NodeID, classes: Int = 0) -> NodeID {
    let element = tree.createElement(localName: name, namespace: .htmlNamespace, in: document)
    if classes > 0 {
      let names = (0..<classes).map { _ in "c\(random(Self.classCount))" }
      let value = names.joined(separator: " ")
      tree.setAttribute(Attribute(localName: "class", value: value), on: element)
    }
    if random(40) == 0 {
      tree.setAttribute(Attribute(localName: "id", value: "id\(elements.count)"), on: element)
    }
    if random(10) == 0 {
      let kind = random(2) == 0 ? "note" : "warning"
      tree.setAttribute(Attribute(localName: "data-kind", value: kind), on: element)
    }
    if name == "a" {
      let scheme = random(2) == 0 ? "https" : "http"
      let url = "\(scheme)://example.test/"
      tree.setAttribute(Attribute(localName: "href", value: url), on: element)
    }
    _ = try? tree.append(element, to: parent)
    if tree.kind(of: parent) != .document || name == "html" {
      elements.append(element)
    }
    return element
  }

  /// The next number of the sequence, from zero up to `bound`.
  private mutating func random(_ bound: Int) -> Int {
    // A linear congruential generator, with Knuth's MMIX constants.
    seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    return Int((seed >> 33) % UInt64(bound))
  }
}
