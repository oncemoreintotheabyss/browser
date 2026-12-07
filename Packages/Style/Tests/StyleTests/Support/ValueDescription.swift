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
    case .content(let content): self.content(content)
    case .counterChanges(let changes): counterChanges(changes)
    case .display(let display): display.keyword ?? "\(display)"
    case .fontFamily(let families): families.map(family).joined(separator: ", ")
    case .fontSize(let size): fontSize(size)
    case .fontStyle(let style): fontStyle(style)
    case .fontWeight(let weight): fontWeight(weight)
    case .integer(let integer): "integer \(integer)"
    case .keyword(let keyword): keyword
    case .length(let length): self.length(length)
    case .listStyleType(let type): listStyleType(type)
    case .number(let number): "number \(self.number(number))"
    case .tokens(let tokens): "tokens(\(tokens.count))"
    }
  }

  static func layer(_ value: BackgroundLayerValue) -> String {
    switch value {
    case .box(let box): box.rawValue
    case .gradient(let gradient): "\(gradient)"
    case .image(.none): "none"
    case .image(.url(let reference)): "url(\(reference.url))"
    case .image(.gradient(let gradient)): "\(gradient)"
    case .position(let horizontal, let vertical): offset(horizontal) + " " + offset(vertical)
    case .repeatStyle(let style): style.horizontal.rawValue + " " + style.vertical.rawValue
    case .size(.contain): "contain"
    case .size(.cover): "cover"
    case .size(.explicit(let width, let height)):
      (width.map(length) ?? "auto") + " " + (height.map(length) ?? "auto")
    }
  }

  static func offset(_ offset: PositionOffset) -> String {
    (offset.isFromFarEdge ? "far " : "") + length(offset.offset)
  }

  static func length(_ length: SpecifiedLength) -> String {
    var parts = length.terms.map { number($0.value) + $0.unit.rawValue }
    if let percentage = length.percentage { parts.append(number(percentage) + "%") }
    parts += length.calculations.map(CalculationDescription.text)
    return parts.count == 1 ? parts[0] : "calc(" + parts.joined(separator: " + ") + ")"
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
    case .items(let items):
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
      }.joined(separator: " ")
    }
  }
}
