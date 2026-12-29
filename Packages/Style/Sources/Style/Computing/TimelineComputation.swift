import CSSParser

/// Computes Scroll-driven Animations 1's longhands from their cascaded
/// values, as the spec's "Computed value" lines say: lists as specified,
/// names as written, and lengths absolute with percentages kept.
///
/// [Scroll-driven Animations 1](https://drafts.csswg.org/scroll-animations-1/)
struct TimelineComputation {
  /// The longhand being computed.
  private let name: String
  private let lengths: LengthContext

  /// Computes `value` for the longhand `name` into `timelines`, against the
  /// parent's values and the element's lengths.
  static func compute(
    _ name: String, _ value: DeclaredValue, parent: TimelineValues, lengths: LengthContext,
    into timelines: inout TimelineValues
  ) {
    guard TimelineValues.longhands[name] != nil else { return }
    switch value {
    case .cssWide(.inherit):
      timelines.set(name, to: parent.value(of: name))
    case .specified(let specified):
      let computer = Self(name: name, lengths: lengths)
      timelines.set(name, to: computer.value(specified))
    default:
      timelines.set(name, to: nil)
    }
  }

  /// A keyword, or a list of items one comma apart.
  private func value(_ value: SpecifiedValue) -> String? {
    guard case .list(let items) = value else { return item(value) }
    let written = items.compactMap(item)
    return written.count == items.count ? written.joined(separator: ", ") : nil
  }

  private func item(_ value: SpecifiedValue) -> String? {
    switch value {
    case .customIdent(let name): CSSSerialization.identifier(name)
    case .keyword(let keyword): keyword
    case .length(let length): lengthPercentage(length)
    case .list(let parts): pair(parts)
    default: nil
    }
  }

  /// An item of two parts: an inset's sides, or a range's name and offset.
  private func pair(_ parts: [SpecifiedValue]) -> String? {
    if name == "view-timeline-inset" { return inset(parts) }
    return range(parts)
  }

  /// `[ auto | <length-percentage> ]{1,2}`: the end left out when it is the start.
  private func inset(_ sides: [SpecifiedValue]) -> String? {
    let written = sides.compactMap(item)
    guard written.count == sides.count, let start = written.first else { return nil }
    return written.count == 2 && written[1] != start ? "\(start) \(written[1])" : start
  }

  /// `<timeline-range-name> <length-percentage>`: the offset left out when
  /// it is the default, 0% for a start and 100% for an end.
  private func range(_ parts: [SpecifiedValue]) -> String? {
    guard parts.count == 2, case .keyword(let rangeName) = parts[0],
      case .length(let length) = parts[1]
    else { return nil }
    let offset = lengthPercentage(length)
    let defaultOffset = name == "animation-range-end" ? "100%" : "0%"
    return offset == defaultOffset ? rangeName : "\(rangeName) \(offset)"
  }

  private func lengthPercentage(_ length: SpecifiedLength) -> String {
    ComputedValueSerialization.lengthPercentage(lengths.lengthPercentage(length))
  }
}
