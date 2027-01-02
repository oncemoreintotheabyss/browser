import Typesetting

/// The places on a line where justification may add room
/// ([CSS Text 3, section 6.4.5](https://drafts.csswg.org/css-text-3/#justify-opportunities)),
/// each named by the cluster whose right side it is at.
///
/// Word separators and the sides of block scripts' characters come first. The
/// sides of clustered scripts' characters are only used on a line with
/// neither.
struct JustificationOpportunities {
  /// The clusters that get wider, by the UTF-16 offset each starts at.
  let clusters: Set<Int>

  /// The right edge of each of them on the line.
  let edges: [Double]

  init(on line: TextLine, of text: [UInt16]) {
    let units = Self.units(on: line, of: text)
    var separating: [Unit] = []
    var clustered: [Unit] = []
    for (index, unit) in units.enumerated() {
      let next = index + 1 < units.count ? units[index + 1] : nil
      switch Self.kind(of: unit, before: next) {
      case .block, .space: separating.append(unit)
      case .clustered: clustered.append(unit)
      case .other, nil: break
      }
    }
    let widened = separating.isEmpty ? clustered : separating
    clusters = Set(widened.compactMap(\.cluster))
    edges = widened.map(\.right)
  }

  /// What is on the line, from left to right: a shaped cluster, or an atomic
  /// inline, which has none.
  private struct Unit {
    var cluster: Int?
    var left: Double
    var right: Double
    var scalar: Unicode.Scalar = "\u{FFFC}"
    var justificationClass = JustificationClass.other
  }

  /// The kind of opportunity at the right side of `unit`, if there is one.
  private static func kind(of unit: Unit, before next: Unit?) -> JustificationClass? {
    guard unit.cluster != nil else { return nil }
    if unit.justificationClass == .space { return .space }
    guard let next, next.cluster != nil, next.justificationClass != .space,
      !(unit.scalar.isDashOrLeader && next.scalar.isDashOrLeader)
    else { return nil }
    let sides = [unit.justificationClass, next.justificationClass]
    return [.block, .clustered].first(where: sides.contains)
  }

  /// Everything after the line's last tab, whose stop would move.
  private static func units(on line: TextLine, of text: [UInt16]) -> [Unit] {
    let start = text[line.range].lastIndex(of: 0x09) ?? line.range.lowerBound
    let classes = classes(of: text, in: start..<line.range.upperBound)
    let atomics = line.atomicInlines.map { Unit(left: $0.offset, right: $0.offset) }
    let clusters = line.runs.flatMap { run in
      run.run.clusters.compactMap { cluster -> Unit? in
        guard let (scalar, justificationClass) = classes[cluster.offset] else { return nil }
        return Unit(
          cluster: cluster.offset,
          left: run.offset + cluster.left,
          right: run.offset + cluster.right,
          scalar: scalar,
          justificationClass: justificationClass
        )
      }
    }
    return (clusters + atomics).sorted { $0.left < $1.left }
  }

  /// The characters of a range, by the UTF-16 offset each starts at. One
  /// with no class of its own takes that of the one before it.
  private static func classes(of text: [UInt16], in range: Range<Int>)
    -> [Int: (Unicode.Scalar, JustificationClass)]
  {
    var classes: [Int: (Unicode.Scalar, JustificationClass)] = [:]
    var offset = range.lowerBound
    var previous = JustificationClass.other
    for scalar in String(decoding: text[range], as: UTF16.self).unicodeScalars {
      previous = JustificationClass(scalar) ?? previous
      classes[offset] = (scalar, previous)
      offset += UTF16.width(scalar)
    }
    return classes
  }
}

extension ShapedRun {
  /// Where a cluster's glyphs are, relative to the run's origin.
  struct ClusterExtent {
    var offset: Int
    var left: Double
    var right: Double

    /// The indices of its glyphs.
    var glyphs: Range<Int>
  }

  /// The run's clusters from left to right.
  var clusters: [ClusterExtent] {
    var clusters: [ClusterExtent] = []
    for (index, glyph) in glyphs.enumerated() {
      let left = glyph.position.x
      if var last = clusters.last, last.offset == glyph.cluster {
        last.left = min(last.left, left)
        last.right += glyph.advance
        last.glyphs = last.glyphs.lowerBound..<(index + 1)
        clusters[clusters.count - 1] = last
      } else {
        clusters.append(
          ClusterExtent(
            offset: glyph.cluster, left: left, right: left + glyph.advance,
            glyphs: index..<(index + 1)))
      }
    }
    return clusters
  }
}
