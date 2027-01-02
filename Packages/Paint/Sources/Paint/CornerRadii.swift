import DisplayList
import Layout
import StyleOutput

/// The used radii of a box's four corners, outer border edge.
///
/// [CSS Backgrounds 3, section 5.1](https://drafts.csswg.org/css-backgrounds-3/#border-radius):
/// percentages of a horizontal radius refer to the width of the border box
/// and of a vertical one to its height. Section 5.5: "Let f = min(Li/Si),
/// where i ∈ {top, right, bottom, left}, Si is the sum of the two
/// corresponding radii of the corners on side i, and Ltop = Lbottom = the
/// width of the box, and Lleft = Lright = the height of the box. If f < 1,
/// then all corner radii are reduced by multiplying them by f."
struct CornerRadii: Hashable {
  var topLeft: Size
  var topRight: Size
  var bottomRight: Size
  var bottomLeft: Size

  static let zero = Self(topLeft: .zero, topRight: .zero, bottomRight: .zero, bottomLeft: .zero)

  init(topLeft: Size, topRight: Size, bottomRight: Size, bottomLeft: Size) {
    self.topLeft = topLeft
    self.topRight = topRight
    self.bottomRight = bottomRight
    self.bottomLeft = bottomLeft
  }

  /// The radii `style` gives a box whose border box is `borderBox`.
  init(style: ComputedStyle, borderBox: Rectangle) {
    let corners = InsetShape.Corners(
      topLeft: style.borderTopLeftRadius, topRight: style.borderTopRightRadius,
      bottomRight: style.borderBottomRightRadius, bottomLeft: style.borderBottomLeftRadius)
    self.init(corners: corners, percentagesOf: borderBox.size, fitting: borderBox.size)
  }

  /// The radii of `corners`, percentages being of `reference`, reduced to
  /// fit a rectangle of size `size`.
  init(corners: InsetShape.Corners, percentagesOf reference: Size, fitting size: Size) {
    let width = size.width
    let height = size.height
    func resolved(_ radius: CornerRadius) -> Size {
      Size(
        width: max(0, radius.horizontal.resolved(against: reference.width)),
        height: max(0, radius.vertical.resolved(against: reference.height)))
    }
    self.init(
      topLeft: resolved(corners.topLeft),
      topRight: resolved(corners.topRight),
      bottomRight: resolved(corners.bottomRight),
      bottomLeft: resolved(corners.bottomLeft)
    )
    let factors = [
      width / (topLeft.width + topRight.width),
      width / (bottomLeft.width + bottomRight.width),
      height / (topLeft.height + bottomLeft.height),
      height / (topRight.height + bottomRight.height),
    ].filter(\.isFinite)
    let factor = factors.min() ?? 1
    if factor < 1 {
      self = scaled(by: factor)
    }
  }

  /// Whether every corner is square.
  var isZero: Bool { self == .zero }

  /// The radii of the padding edge, inside borders `border` wide.
  ///
  /// Section 5.2: "The padding edge (inner border) radius is the outer
  /// border radius minus the corresponding border thickness. In the case
  /// where this results in a negative value, the inner radius is zero."
  func inset(by border: EdgeSizes) -> Self {
    func inner(_ outer: Size, horizontal: Double, vertical: Double) -> Size {
      Size(width: max(0, outer.width - horizontal), height: max(0, outer.height - vertical))
    }
    return Self(
      topLeft: inner(topLeft, horizontal: border.left, vertical: border.top),
      topRight: inner(topRight, horizontal: border.right, vertical: border.top),
      bottomRight: inner(bottomRight, horizontal: border.right, vertical: border.bottom),
      bottomLeft: inner(bottomLeft, horizontal: border.left, vertical: border.bottom)
    )
  }

  /// `rectangle` with these corners.
  func rounding(_ rectangle: Rectangle) -> RoundedRectangle {
    RoundedRectangle(
      rectangle: rectangle,
      topLeft: topLeft,
      topRight: topRight,
      bottomRight: bottomRight,
      bottomLeft: bottomLeft
    )
  }

  private func scaled(by factor: Double) -> Self {
    func scaled(_ size: Size) -> Size {
      Size(width: size.width * factor, height: size.height * factor)
    }
    return Self(
      topLeft: scaled(topLeft),
      topRight: scaled(topRight),
      bottomRight: scaled(bottomRight),
      bottomLeft: scaled(bottomLeft)
    )
  }
}

extension RoundedRectangle {
  /// Whether every corner is square.
  var isSquare: Bool {
    [topLeft, topRight, bottomRight, bottomLeft].allSatisfy { $0.width <= 0 || $0.height <= 0 }
  }
}
