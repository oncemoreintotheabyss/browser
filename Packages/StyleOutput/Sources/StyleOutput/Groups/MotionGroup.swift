/// The Motion Path properties that place a box on its `offset-path`: none of
/// them inherit. Nothing moves boxes along a path yet.
struct MotionGroup: Hashable, Sendable {
  var offsetAnchor = OffsetAnchor.auto
  var offsetDistance = LengthPercentage.length(pixels: 0)
  var offsetPath = OffsetPath.none
  var offsetPosition = OffsetPosition.normal
  var offsetRotate = OffsetRotate.auto

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    offsetAnchor = try container.value(of: .offsetAnchor, default: offsetAnchor)
    offsetDistance = try container.value(of: .offsetDistance, default: offsetDistance)
    offsetPath = try container.value(of: .offsetPath, default: offsetPath)
    offsetPosition = try container.value(of: .offsetPosition, default: offsetPosition)
    offsetRotate = try container.value(of: .offsetRotate, default: offsetRotate)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(offsetAnchor, as: .offsetAnchor, unless: initial.offsetAnchor)
    try container.encode(offsetDistance, as: .offsetDistance, unless: initial.offsetDistance)
    try container.encode(offsetPath, as: .offsetPath, unless: initial.offsetPath)
    try container.encode(offsetPosition, as: .offsetPosition, unless: initial.offsetPosition)
    try container.encode(offsetRotate, as: .offsetRotate, unless: initial.offsetRotate)
  }
}

extension ComputedStyle {
  /// `offset-anchor`, the point of the box put on its path (Motion Path 1).
  /// Initial value: `auto`.
  public var offsetAnchor: OffsetAnchor {
    get { motion.value.offsetAnchor }
    set { motion.value.offsetAnchor = newValue }
  }

  /// `offset-distance`, how far along its path the box is (Motion Path 1).
  /// Initial value: 0.
  public var offsetDistance: LengthPercentage {
    get { motion.value.offsetDistance }
    set { motion.value.offsetDistance = newValue }
  }

  /// `offset-path`, the path the box is moved along (Motion Path 1).
  /// Initial value: `none`.
  public var offsetPath: OffsetPath {
    get { motion.value.offsetPath }
    set { motion.value.offsetPath = newValue }
  }

  /// `offset-position`, where the box's path starts (Motion Path 1).
  /// Initial value: `normal`.
  public var offsetPosition: OffsetPosition {
    get { motion.value.offsetPosition }
    set { motion.value.offsetPosition = newValue }
  }

  /// `offset-rotate`, how the box turns along its path (Motion Path 1).
  /// Initial value: `auto`.
  public var offsetRotate: OffsetRotate {
    get { motion.value.offsetRotate }
    set { motion.value.offsetRotate = newValue }
  }
}
