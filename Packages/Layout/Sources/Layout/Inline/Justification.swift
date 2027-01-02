import StyleOutput
import Typesetting

/// Widens a line so that its content fills the line box.
///
/// [CSS Text 3, section 6.4](https://drafts.csswg.org/css-text-3/#justification)
/// leaves the method to the user agent. Ours shares the room equally among the
/// line's ``JustificationOpportunities``.
struct Justification {
  /// The paragraph's text, in UTF-16 code units.
  let text: [UInt16]

  /// The `text-justify` of a span, or of the nearest common ancestor of two.
  let textJustify: (Int, Int) -> TextJustify

  /// `line` widened to `width`, and how much room each opportunity got: nil
  /// when it has none or is too wide already.
  func justified(_ line: TextLine, to width: Double) -> (line: TextLine, added: Double)? {
    let free = width - line.width
    guard free > 0 else { return nil }
    let opportunities = JustificationOpportunities(on: line, of: text, textJustify: textJustify)
    guard !opportunities.edges.isEmpty else { return nil }
    let added = free / Double(opportunities.edges.count)
    /// Where what starts or ends at `position` goes.
    func moved(_ position: Double) -> Double {
      position + added * Double(opportunities.edges.count { $0 <= position + Self.tolerance })
    }
    var result = line
    for index in line.runs.indices {
      let run = line.runs[index]
      let origin = moved(run.offset)
      result.runs[index].offset = origin
      result.runs[index].run = run.run.widened(at: opportunities.clusters, by: added)
    }
    for index in line.atomicInlines.indices {
      result.atomicInlines[index].offset = moved(line.atomicInlines[index].offset)
    }
    for index in line.inlineBoxFragments.indices {
      let fragment = line.inlineBoxFragments[index]
      let left = moved(fragment.offset)
      result.inlineBoxFragments[index].offset = left
      result.inlineBoxFragments[index].width = moved(fragment.offset + fragment.width) - left
    }
    result.width = width
    return (result, added)
  }

  private static let tolerance = 1e-6
}

extension ShapedRun {
  /// The run with `added` more room at the right side of some clusters.
  fileprivate func widened(at widenedClusters: Set<Int>, by added: Double) -> ShapedRun {
    var result = self
    var shift = 0.0
    for cluster in clusters {
      for index in cluster.glyphs {
        result.glyphs[index].position.x += shift
      }
      guard widenedClusters.contains(cluster.offset) else { continue }
      result.glyphs[cluster.glyphs.upperBound - 1].advance += added
      shift += added
    }
    result.advance += shift
    return result
  }
}
