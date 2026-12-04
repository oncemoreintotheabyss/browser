/// The browser's windows and tabs at one moment, saved so that they can be
/// opened again after a relaunch.
public struct SavedSession: Codable, Equatable, Sendable {
  /// The windows, in no particular order.
  public var windows: [SavedWindow]

  public init(windows: [SavedWindow]) {
    self.windows = windows
  }
}
