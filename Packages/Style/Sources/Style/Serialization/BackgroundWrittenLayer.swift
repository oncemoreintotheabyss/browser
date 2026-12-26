import CSSParser
import Infra

/// One layer of a valid `background` declaration, its parts as written, for
/// `BackgroundSpecifiedShorthand`.
struct BackgroundWrittenLayer {
  var color: String?
  var image: String?
  var position: [String] = []
  var sizeParts: [String] = []
  var repeatParts: [String] = []
  var attachment: String?
  var visualBoxes: [String] = []
  var otherClips: [String] = []

  /// The boxes `background-origin` takes.
  static let originBoxes: Set<String> = ["border-box", "content-box", "padding-box"]

  /// Nil when a component is none of a layer's parts, or has no serialization here.
  init?(_ components: [CSSComponentValue]) {
    var isSize = false
    for component in components {
      if component.tokenKind == .delimiter("/") {
        isSize = true
        continue
      }
      if isSize, sizeParts.count < 2, let part = Self.sizePart(component) {
        sizeParts.append(part)
        continue
      }
      isSize = false
      guard add(component) else { return nil }
    }
  }

  var positionX: String { position.isEmpty ? "0%" : axes[0] }
  var positionY: String { position.isEmpty ? "0%" : axes[1] }

  private var axes: [String] {
    BackgroundSpecifiedSerialization.positionGroups(position).map { $0.joined(separator: " ") }
  }

  var size: String {
    sizeParts.isEmpty ? "auto" : BackgroundSpecifiedSerialization.size(sizeParts)
  }

  var repeatStyle: String {
    repeatParts.isEmpty ? "repeat" : BackgroundSpecifiedSerialization.repeatStyle(repeatParts)
  }

  /// The first box: one box sets both `background-origin` and `background-clip`; with only
  /// `border-area` or `text`, which no origin can be, the origin is `border-box`.
  var origin: String {
    visualBoxes.first ?? (otherClips.isEmpty ? "padding-box" : "border-box")
  }

  /// `border-area` and `text` in that order when given, else the second box, else the first.
  var clip: String {
    if !otherClips.isEmpty {
      return ["border-area", "text"].filter(otherClips.contains).joined(separator: " ")
    }
    return visualBoxes.last ?? "border-box"
  }

  /// Files one component under its part; false when it is none of them.
  private mutating func add(_ component: CSSComponentValue) -> Bool {
    if case .identifier(let name) = component.tokenKind {
      add(keyword: name.asciiLowercased())
      return true
    }
    if SpecifiedComponent.isLength(component), let length = SpecifiedComponent.length(component) {
      position.append(length)
    } else if let image = BackgroundImageSpecifiedSerialization.value(of: [component]) {
      self.image = image
    } else if let color = SpecifiedComponent.color(component) {
      self.color = color
    } else {
      return false
    }
    return true
  }

  private mutating func add(keyword: String) {
    if Self.repeatKeywords.contains(keyword) {
      repeatParts.append(keyword)
    } else if Self.attachmentKeywords.contains(keyword) {
      attachment = keyword
    } else if Self.originBoxes.contains(keyword) {
      visualBoxes.append(keyword)
    } else if keyword == "border-area" || keyword == "text" {
      otherClips.append(keyword)
    } else if Self.positionKeywords.contains(keyword) {
      position.append(keyword)
    } else if keyword == "none" {
      image = keyword
    } else {
      color = keyword
    }
  }

  private static func sizePart(_ component: CSSComponentValue) -> String? {
    if case .identifier(let name) = component.tokenKind {
      let keyword = name.asciiLowercased()
      return ["auto", "contain", "cover"].contains(keyword) ? keyword : nil
    }
    return SpecifiedComponent.length(component)
  }

  private static let repeatKeywords: Set<String> = [
    "no-repeat", "repeat", "repeat-x", "repeat-y", "round", "space",
  ]
  private static let attachmentKeywords: Set<String> = ["fixed", "local", "scroll"]
  private static let positionKeywords: Set<String> = [
    "bottom", "center", "left", "right", "top", "x-end", "x-start", "y-end", "y-start",
  ]
}
