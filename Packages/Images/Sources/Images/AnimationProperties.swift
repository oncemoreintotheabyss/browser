import ImageIO

/// Reads an animation's timing from ImageIO's per-format properties. Each
/// format has its own dictionary with the same keys (`LoopCount`,
/// `DelayTime`, `UnclampedDelayTime`, `FrameInfo`; see `CGImageProperties.h`).
enum AnimationProperties {
  /// The formats ImageIO animates, by their dictionary.
  private enum Format: CaseIterable {
    case avis
    case gif
    case heics
    case png
    case webp

    var dictionaryKey: CFString {
      switch self {
      case .avis: kCGImagePropertyAVISDictionary
      case .gif: kCGImagePropertyGIFDictionary
      case .heics: kCGImagePropertyHEICSDictionary
      case .png: kCGImagePropertyPNGDictionary
      case .webp: kCGImagePropertyWebPDictionary
      }
    }

    /// GIF's NETSCAPE loop count is how many times to repeat after the
    /// first play; the others count plays. 0 is forever in all of them.
    func repetition(loopCount: Int?) -> AnimationTimeline.Repetition {
      guard let loopCount else { return .times(1) }
      if loopCount == 0 {
        return .forever
      }
      return self == .gif ? .times(loopCount + 1) : .times(loopCount)
    }
  }

  /// The timeline of `source`, or `nil` when it is not an animation: one
  /// frame, or a format ImageIO does not animate (an ICO's entries are not
  /// frames).
  static func timeline(of source: CGImageSource) -> AnimationTimeline? {
    let frameCount = CGImageSourceGetCount(source)
    guard frameCount > 1,
      let container = CGImageSourceCopyProperties(source, nil) as? [CFString: Any],
      let format = Format.allCases.first(where: { container[$0.dictionaryKey] != nil }),
      let animation = container[format.dictionaryKey] as? [CFString: Any]
    else { return nil }
    let frameInfo = animation["FrameInfo" as CFString] as? [[CFString: Any]] ?? []
    let durations = (0..<frameCount).map { index in
      let frame = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
      let perFrame = frame?[format.dictionaryKey] as? [CFString: Any] ?? [:]
      let fromContainer = index < frameInfo.count ? frameInfo[index] : [:]
      return delay(in: perFrame) ?? delay(in: fromContainer) ?? .zero
    }
    let loopCount = animation["LoopCount" as CFString] as? Int
    return AnimationTimeline(
      frameDurations: durations, repetition: format.repetition(loopCount: loopCount))
  }

  /// The unclamped delay if there is one, else ImageIO's clamped delay.
  /// ImageIO clamps GIF, WebP, and HEICS delays to at least 100
  /// milliseconds and APNG's to 50, which is not what browsers do.
  private static func delay(in dictionary: [CFString: Any]) -> Duration? {
    let seconds =
      dictionary["UnclampedDelayTime" as CFString] as? Double
      ?? dictionary["DelayTime" as CFString] as? Double
    return seconds.map { Duration.milliseconds(Int(($0 * 1000).rounded())) }
  }
}
