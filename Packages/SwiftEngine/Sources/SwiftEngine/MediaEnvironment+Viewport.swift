import DisplayList
import Style

extension MediaEnvironment {
  /// What this engine styles a page for. It runs pages' scripts (`PageScripting`), so
  /// `@media (scripting)` matches and `noscript` is hidden.
  init(viewport: Size, scale: Double) {
    self.init(
      width: viewport.width, height: viewport.height, resolution: scale, scripting: .enabled)
  }
}
