import DisplayList
import StyleOutput

/// How large a replaced element's content is drawn, from `object-fit`.
///
/// [CSS Images 4, section 5.1](https://drafts.csswg.org/css-images-4/#the-object-fit)
struct ObjectSize {
  let fit: ObjectFit

  /// The content's natural size.
  let natural: Size

  /// The concrete object size in a content box of size `box`.
  func size(in box: Size) -> Size {
    let across = box.width / natural.width
    let down = box.height / natural.height
    switch fit {
    case .contain: return scaled(by: min(across, down))
    case .cover: return scaled(by: max(across, down))
    case .coverScaleDown: return scaled(by: min(1, max(across, down)))
    case .fill: return box
    case .none: return natural
    case .scaleDown: return scaled(by: min(1, across, down))
    }
  }

  private func scaled(by factor: Double) -> Size {
    Size(width: natural.width * factor, height: natural.height * factor)
  }
}
