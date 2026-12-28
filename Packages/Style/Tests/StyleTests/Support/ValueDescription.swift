import Foundation
import Style
import StyleOutput

/// Compact, CSS-like text for parsed values, for golden files.
enum ValueDescription {
  static func number(_ value: Double) -> String {
    if value == value.rounded(), abs(value) < 1e15 { return String(Int(value)) }
    var text = String(format: "%.4f", value)
    while text.hasSuffix("0") { text.removeLast() }
    if text.hasSuffix(".") { text.removeLast() }
    return text
  }

  static func declared(_ value: DeclaredValue) -> String {
    switch value {
    case .cssWide(let keyword): keyword.rawValue
    case .specified(let specified): self.specified(specified)
    case .unparsed(let unparsed): "unparsed(\(unparsed.declaredName))"
    }
  }

  static func specified(_ value: SpecifiedValue) -> String {
    switch value {
    case .backgroundLayers(let values): values.map(layer).joined(separator: ", ")
    case .color(let color): self.color(color)
    case .colorScheme(let scheme): colorScheme(scheme)
    case .contain(let containment): self.containment(containment)
    case .content(let content): self.content(content)
    case .counterChanges(let changes): counterChanges(changes)
    case .display(let display): display.keyword ?? "\(display)"
    case .easingFunctions(let functions): "easing \(functions)"
    case .fontFamily(let families): families.map(family).joined(separator: ", ")
    case .fontFeatureSettings(let settings):
      settings.isEmpty
        ? "features normal"
        : "features " + settings.map { "\($0.tag)=\($0.value)" }.joined(separator: " ")
    case .fontSize(let size): fontSize(size)
    case .fontStyle(let style): fontStyle(style)
    case .fontWeight(let weight): fontWeight(weight)
    case .hyphenationCharacterLimits(let limits): characterLimits(limits)
    case .gridLine, .gridTemplateAreas, .gridTrackList, .gridTracks: grid(value)
    case .initialLetter(.normal): "normal"
    case .initialLetter(.letter(let size, let sink)): "letter \(number(size)) sink \(sink)"
    case .integer(let integer): "integer \(integer)"
    case .keyword(let keyword): keyword
    case .keywords(let keywords): "keywords " + keywords.joined(separator: " ")
    case .length(let length): self.length(length)
    case .lengthPair(let horizontal, let vertical):
      self.length(horizontal) + " " + self.length(vertical)
    case .listStyleType(let type): listStyleType(type)
    case .mathDepthAddition(let addition): "add(\(addition))"
    case .number(let number): "number \(self.number(number))"
    case .scale(.none): "scale none"
    case .scale(.factors(let scaleX, let scaleY, let scaleZ)):
      "scale " + [scaleX, scaleY, scaleZ].map(number).joined(separator: " ")
    case .shadows(let shadows):
      shadows.isEmpty
        ? "none"
        : shadows.map { shadow in
          ([shadow.isInset ? "inset" : nil, shadow.color.map(color)]
            + [shadow.offsetX, shadow.offsetY].map(length)
            + [shadow.blur.map(length), shadow.spread.map(length)])
            .compactMap(\.self).joined(separator: " ")
        }.joined(separator: ", ")
    case .textDecorationLine(let line): textDecorationLine(line)
    case .times(let times): "times " + times.map { number($0) + "s" }.joined(separator: ", ")
    case .tokens(let tokens): "tokens(\(tokens.count))"
    case .transform(let functions):
      functions.isEmpty
        ? "transform none" : "transform " + functions.map(transform).joined(separator: " ")
    case .whiteSpaceTrim(let trim): "trim " + trim.keywords.joined(separator: " ")
    }
  }

  private static func transform(_ function: SpecifiedTransformFunction) -> String {
    switch function {
    case .matrix(let matrix): "matrix(\(matrix.entries.map(number).joined(separator: " ")))"
    case .rotate(let degrees): "rotate(\(number(degrees)))"
    case .scale(let horizontal, let vertical): "scale(\(number(horizontal)) \(number(vertical)))"
    case .skew(let horizontal, let vertical): "skew(\(number(horizontal)) \(number(vertical)))"
    case .translate(let horizontal, let vertical):
      "translate(\(length(horizontal)) \(length(vertical)))"
    }
  }

  static func grid(_ value: SpecifiedValue) -> String {
    switch value {
    case .gridLine(let line): "grid-line \(line)"
    case .gridTemplateAreas(let areas): self.areas(areas)
    case .gridTrackList(let components): trackList(components)
    case .gridTracks(let tracks): tracks.isEmpty ? "tracks none" : "tracks \(tracks.map(track))"
    default: "\(value)"
    }
  }

  static func areas(_ areas: GridTemplateAreas) -> String {
    guard !areas.rows.isEmpty else { return "areas none" }
    let rows = areas.rows.map { row in "\"" + row.map { $0 ?? "." }.joined(separator: " ") + "\"" }
    return "areas " + rows.joined(separator: " ")
  }

  static func trackList(_ components: [SpecifiedTrackListComponent]) -> String {
    guard !components.isEmpty else { return "track-list none" }
    return "track-list " + components.map(trackListComponent).joined(separator: " ")
  }

  static func trackListComponent(_ component: SpecifiedTrackListComponent) -> String {
    switch component {
    case .lineNames(let names): "[" + names.joined(separator: " ") + "]"
    case .size(let size): track(size)
    case .repetition(let count, let components):
      "repeat(\(repetitionCount(count)), "
        + components.map(trackListComponent).joined(separator: " ") + ")"
    }
  }

  static func repetitionCount(_ count: GridTrackRepetition.Count) -> String {
    switch count {
    case .times(let times): String(times)
    case .autoFill: "auto-fill"
    case .autoFit: "auto-fit"
    }
  }

  static func track(_ size: SpecifiedTrackSize) -> String {
    switch size {
    case .breadth(let breadth): self.breadth(breadth)
    case .minmax(let minimum, let maximum): "minmax(\(breadth(minimum)), \(breadth(maximum)))"
    case .fitContent(let limit): "fit-content(\(length(limit)))"
    }
  }

  static func breadth(_ breadth: SpecifiedTrackBreadth) -> String {
    switch breadth {
    case .length(let value): length(value)
    case .flex(let fraction): number(fraction) + "fr"
    case .minContent: "min-content"
    case .maxContent: "max-content"
    case .auto: "auto"
    }
  }

  static func layer(_ value: BackgroundLayerValue) -> String {
    switch value {
    case .attachment(let attachment): attachment.rawValue
    case .box(let box): box.rawValue
    case .clip(let clip): clip.rawValue
    case .gradient(let gradient): "\(gradient)"
    case .image(.none): "none"
    case .image(.url(let reference)): "url(\(reference.url))"
    case .image(.gradient(let gradient)): "\(gradient)"
    case .offset(let axis): offset(axis)
    case .position(let horizontal, let vertical): offset(horizontal) + " " + offset(vertical)
    case .repeatStyle(let style): style.horizontal.rawValue + " " + style.vertical.rawValue
    case .size(.contain): "contain"
    case .size(.cover): "cover"
    case .size(.explicit(let width, let height)):
      (width.map(length) ?? "auto") + " " + (height.map(length) ?? "auto")
    }
  }

  static func offset(_ offset: PositionOffset) -> String {
    (offset.isLogical ? "logical " : "") + (offset.isFromFarEdge ? "far " : "")
      + length(offset.offset)
  }

  static func length(_ length: SpecifiedLength) -> String {
    var parts = length.terms.map { number($0.value) + $0.unit.rawValue }
    if let percentage = length.percentage { parts.append(number(percentage) + "%") }
    parts += length.calculations.map(CalculationDescription.text)
    return parts.count == 1 ? parts[0] : "calc(" + parts.joined(separator: " + ") + ")"
  }

  static func colorScheme(_ value: ColorSchemeValue) -> String {
    guard !value.schemes.isEmpty else { return "normal" }
    return "schemes(\(value.schemes.joined(separator: " ")))" + (value.isOnly ? " only" : "")
  }

  static func containment(_ containment: Containment) -> String {
    [
      containment.size ? "size" : nil, containment.inlineSize ? "inline-size" : nil,
      containment.layout ? "layout" : nil, containment.style ? "style" : nil,
      containment.paint ? "paint" : nil,
    ].compactMap(\.self).joined(separator: " ")
  }

  static func textDecorationLine(_ line: TextDecorationLine) -> String {
    [
      line.underline ? "underline" : nil, line.overline ? "overline" : nil,
      line.lineThrough ? "line-through" : nil, line.blink ? "blink" : nil,
    ].compactMap(\.self).joined(separator: " ")
  }

  static func characterLimits(_ limits: HyphenationCharacterLimits) -> String {
    let values = [limits.word, limits.before, limits.after]
    return "limits " + values.map { $0.map(String.init) ?? "auto" }.joined(separator: " ")
  }

  static func counterChanges(_ changes: [CounterChange]) -> String {
    guard !changes.isEmpty else { return "none" }
    return changes.map { change in
      let name = change.isReversed ? "reversed(\(change.name))" : change.name
      return change.value.map { "\(name) \($0)" } ?? name
    }.joined(separator: " ")
  }

  static func listStyleType(_ type: ListStyleType) -> String {
    switch type {
    case .counterStyle(let name): "counter-style \(name)"
    case .none: "none"
    case .string(let text): "\"\(text)\""
    }
  }

  static func color(_ color: StyleColor) -> String {
    switch color {
    case .currentColor: return "currentcolor"
    case .absolute(let absolute): return self.color(absolute)
    }
  }

  static func color(_ color: AbsoluteColor) -> String {
    let channels = [color.red, color.green, color.blue].map {
      number(($0 * 255 * 100).rounded() / 100)
    }
    return "rgba(\(channels.joined(separator: ", ")), \(number(color.alpha)))"
  }

  static func family(_ family: FontFamily) -> String {
    switch family {
    case .generic(let generic): generic.rawValue
    case .named(let name): "\"\(name)\""
    }
  }

  static func fontSize(_ size: SpecifiedValue.FontSize) -> String {
    switch size {
    case .absolute(let keyword): keyword
    case .larger: "larger"
    case .length(let length): self.length(length)
    case .smaller: "smaller"
    }
  }

  static func fontStyle(_ style: FontStyle) -> String {
    switch style {
    case .italic: "italic"
    case .normal: "normal"
    case .oblique(let degrees): "oblique \(number(degrees))deg"
    }
  }

  static func fontWeight(_ weight: SpecifiedValue.FontWeight) -> String {
    switch weight {
    case .bolder: "bolder"
    case .lighter: "lighter"
    case .number(let number): self.number(number)
    }
  }

  static func content(_ content: GeneratedContent) -> String {
    switch content {
    case .none: return "none"
    case .normal: return "normal"
    case .items(let items, let alternativeText):
      let alternative = alternativeText.map { " / \"\($0)\"" }.joined()
      return items.map { item in
        switch item {
        case .attribute(let name): "attr(\(name))"
        case .closeQuote: "close-quote"
        case .counter(let name, let style): "counter(\(name), \(style))"
        case .counters(let name, let separator, let style):
          "counters(\(name), \"\(separator)\", \(style))"
        case .noCloseQuote: "no-close-quote"
        case .noOpenQuote: "no-open-quote"
        case .openQuote: "open-quote"
        case .string(let text): "\"\(text)\""
        }
      }.joined(separator: " ") + alternative
    }
  }
}
