import DisplayList
import StyleOutput

extension Color {
  /// A computed color as a display list color. Both are sRGB with
  /// unpremultiplied components from 0 to 1.
  init(_ color: AbsoluteColor) {
    self.init(red: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
  }
}
