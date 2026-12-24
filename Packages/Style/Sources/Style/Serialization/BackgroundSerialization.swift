import StyleOutput

/// The background layer properties as CSS text, layers separated by commas.
enum BackgroundSerialization {
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String {
    switch property {
    case .backgroundClip: list(style.backgroundClip.map(\.rawValue))
    case .backgroundImage: list(style.backgroundImage.map(image))
    case .backgroundOrigin: list(style.backgroundOrigin.map(\.rawValue))
    case .backgroundPosition: list(style.backgroundPosition.map(position))
    case .backgroundRepeat: list(style.backgroundRepeat.map(repeatStyle))
    case .backgroundSize: list(style.backgroundSize.map(size))
    case .objectPosition: position(style.objectPosition)
    default: ""
    }
  }

  private static func list(_ values: [String]) -> String {
    values.joined(separator: ", ")
  }

  static func image(_ image: BackgroundImage) -> String {
    switch image {
    case .none: "none"
    case .url(let reference):
      "url(\"\(reference.url)\")" + (reference.baseURL.map { " from \($0)" } ?? "")
    case .gradient(let gradient): GradientSerialization.gradient(gradient)
    }
  }

  private static func position(_ position: BackgroundPosition) -> String {
    ComputedValueSerialization.lengthPercentage(position.horizontal) + " "
      + ComputedValueSerialization.lengthPercentage(position.vertical)
  }

  private static func repeatStyle(_ repeatStyle: BackgroundRepeat) -> String {
    repeatStyle.horizontal.rawValue + " " + repeatStyle.vertical.rawValue
  }

  private static func size(_ size: BackgroundSize) -> String {
    switch size {
    case .contain: "contain"
    case .cover: "cover"
    case .explicit(let width, let height): side(width) + " " + side(height)
    }
  }

  private static func side(_ value: LengthPercentageOrAuto) -> String {
    value.lengthPercentage.map(ComputedValueSerialization.lengthPercentage) ?? "auto"
  }
}
