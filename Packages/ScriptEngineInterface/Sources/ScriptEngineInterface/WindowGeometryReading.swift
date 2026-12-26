import DOM

/// The page's window geometry, which a window's `innerWidth`, `scrollY`, `outerHeight`,
/// `screen`, `devicePixelRatio`, and their kin read.
///
/// Only the page knows its viewport, how far it is scrolled, where its window is, and on what
/// screen; the engine asks each time a script reads one, so a resize or a scroll counts at
/// once.
///
/// https://drafts.csswg.org/cssom-view/#extensions-to-the-window-interface
@MainActor
public protocol WindowGeometryReading: AnyObject {
  /// The geometry of the window whose document is `document`, as it is now.
  func geometry(of document: NodeID) -> WindowGeometry
}

/// A window's geometry at one moment, in CSS pixels.
///
/// https://drafts.csswg.org/cssom-view/#extensions-to-the-window-interface
public struct WindowGeometry: Equatable, Sendable {
  /// The viewport and how far it is scrolled.
  public var viewport: ViewportGeometry

  /// The browser window on the screen.
  public var frame: WindowFrame

  /// The screen the window is on.
  public var screen: ScreenGeometry

  /// How many device pixels one CSS pixel takes in each direction.
  ///
  /// https://drafts.csswg.org/cssom-view/#dom-window-devicepixelratio
  public var devicePixelRatio: Double

  public init(
    viewport: ViewportGeometry, frame: WindowFrame, screen: ScreenGeometry,
    devicePixelRatio: Double
  ) {
    self.viewport = viewport
    self.frame = frame
    self.screen = screen
    self.devicePixelRatio = devicePixelRatio
  }
}

/// The viewport: its size, scrollbars included (`innerWidth` and `innerHeight`), and the
/// position of its scrolling area (`scrollX` and `scrollY`).
///
/// https://drafts.csswg.org/cssom-view/#dom-window-innerwidth
/// https://drafts.csswg.org/cssom-view/#dom-window-scrollx
public struct ViewportGeometry: Equatable, Sendable {
  public var width: Double
  public var height: Double
  public var scrollX: Double
  public var scrollY: Double

  public init(width: Double, height: Double, scrollX: Double, scrollY: Double) {
    self.width = width
    self.height = height
    self.scrollX = scrollX
    self.scrollY = scrollY
  }
}

/// The browser window, its edges included, relative to the screen's origin: `screenX`,
/// `screenY`, `outerWidth`, and `outerHeight`.
///
/// https://drafts.csswg.org/cssom-view/#dom-window-screenx
/// https://drafts.csswg.org/cssom-view/#dom-window-outerwidth
public struct WindowFrame: Equatable, Sendable {
  public var left: Double
  public var top: Double
  public var width: Double
  public var height: Double

  public init(left: Double, top: Double, width: Double, height: Double) {
    self.left = left
    self.top = top
    self.width = width
    self.height = height
  }
}

/// The screen the window is on, as the `Screen` interface reports it: its size, the part of it
/// windows may use, and its color depth in bits.
///
/// https://drafts.csswg.org/cssom-view/#the-screen-interface
public struct ScreenGeometry: Equatable, Sendable {
  public var width: Double
  public var height: Double
  public var availableWidth: Double
  public var availableHeight: Double
  public var colorDepth: Int

  public init(
    width: Double, height: Double, availableWidth: Double, availableHeight: Double,
    colorDepth: Int
  ) {
    self.width = width
    self.height = height
    self.availableWidth = availableWidth
    self.availableHeight = availableHeight
    self.colorDepth = colorDepth
  }
}
