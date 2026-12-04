import DOM
import DocumentParser
import Foundation
import HTMLParser

// Measures parsing a large document: the tree builder's events alone, the same events
// applied to a `DOMTree`, and serializing the tree back to HTML. Not part of the test run;
// see `script/benchmark`.
//
//   script/benchmark              a generated 8 MB page
//   script/benchmark 2000000      a generated page of about that many bytes
//   script/benchmark page.html    a file

let rounds = 5
let argument = CommandLine.arguments.dropFirst().first
let html: String
let source: String
if let argument, let bytes = Int(argument) {
  html = SyntheticPage.make(bytes: bytes)
  source = "generated page"
} else if let argument {
  guard let data = FileManager.default.contents(atPath: argument) else {
    FileHandle.standardError.write(Data("cannot read \(argument)\n".utf8))
    exit(66)
  }
  html = String(decoding: data, as: UTF8.self)
  source = argument
} else {
  html = SyntheticPage.make(bytes: 8_000_000)
  source = "generated page"
}

let megabytes = Double(html.utf8.count) / 1_000_000
print("\(source): \(String(format: "%.2f", megabytes)) MB, best of \(rounds) rounds")

func report(_ title: String, _ work: () -> Int) {
  let clock = ContinuousClock()
  var best = Duration.seconds(1_000)
  var count = 0
  for _ in 0..<rounds {
    best = min(best, clock.measure { count = work() })
  }
  let seconds = Double(best.components.seconds) + Double(best.components.attoseconds) / 1e18
  let rate = String(format: "%.1f", megabytes / seconds)
  let time = String(format: "%.3f", seconds)
  print("\(title): \(time) s, \(rate) MB/s (\(count))")
}

report("tree builder events, no DOM") {
  var builder = HTMLTreeBuilder(html)
  var events = 0
  while builder.nextEvent() != nil {
    events += 1
  }
  return events
}

report("parse into DOMTree") {
  var tree = DocumentTree()
  let document = tree.parseDocument(html)
  return tree.dom.descendants(of: document).count
}

var tree = DocumentTree()
let document = tree.parseDocument(html)
report("serialize HTML") {
  tree.serializeHTMLFragment(of: document).utf8.count
}
