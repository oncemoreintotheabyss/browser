public import CoreGraphics
public import Foundation
public import Observation
public import SwiftUI

/// One page of web content, made by an ``Engine``: what a tab shows.
///
/// A page owns its navigation history and its content view. Its state is
/// observable with Swift's Observation, so SwiftUI views and
/// `withObservationTracking` see changes to any property below.
@MainActor
public protocol Page: AnyObject, Observable {
  /// The URL of the content being shown, or `nil` before anything has loaded.
  var currentURL: URL? { get }

  /// The title of the content being shown. Empty when there is none.
  var title: String { get }

  /// Whether a navigation is in progress.
  var isLoading: Bool { get }

  /// How much of the current navigation has completed, from `0.0` to `1.0`.
  var estimatedProgress: Double { get }

  /// Whether there is an earlier entry in this page's history to go back to.
  var canGoBack: Bool { get }

  /// Whether there is a later entry in this page's history to go forward to.
  var canGoForward: Bool { get }

  /// Why the most recent navigation failed, or `nil` when it has not failed.
  ///
  /// Set when a navigation fails for any reason, including ones the page
  /// started itself, such as a followed link. Reset to `nil` when the next
  /// navigation starts. A navigation that was stopped is reported with the
  /// reason ``NavigationFailure/Reason/cancelled``.
  var lastNavigationFailure: NavigationFailure? { get }

  /// The site icon of the content being shown, or `nil` while there is none
  /// or it has not been fetched yet.
  ///
  /// The engine tries the document's icons in the order
  /// ``IconLink/ranked(_:pixelSize:pageURL:)`` gives for
  /// ``IconLink/preferredPixelSize``, fetching them as it fetches the page,
  /// and keeps the first that loads. It may keep the previous icon while a
  /// navigation to the same site is under way.
  var icon: PageIcon? { get }

  /// How large the page is drawn: 1 is its own size, 2 twice as large.
  /// The page is laid out again for the width it then has, as CSS `zoom`
  /// on the root element does, and keeps it across navigations until
  /// changed. The app sets it; engines limit it to ``PageZoom/range``.
  var zoom: Double { get set }

  /// Whether the page's sound and video are held: what is playing pauses,
  /// and nothing starts, whoever asks, until this is `false` again. Then
  /// what was paused plays on, and what was refused waits to be asked
  /// again. Kept across navigations. The app sets it, for a page that must
  /// not be heard; it starts `false`.
  var isMediaSuspended: Bool { get set }

  /// How much of the top of the page's content view the window's title bar
  /// lies over, in points. A document the engine lays out itself, such as a
  /// text file's, starts below it and scrolls under it; a web page has its
  /// own layout, which this leaves alone. The app sets it; it starts at 0.
  var topInset: Double { get set }

  /// The folder downloads are saved in. The app sets it; until then it is
  /// the user's Downloads folder.
  var downloadsFolder: URL { get set }

  /// Called with each download the page starts, whoever started it: the
  /// app keeps the ones it is told about. A page with no handler still
  /// downloads, and nobody is told.
  var downloadStarted: ((any Download) -> Void)? { get set }

  /// Called with the address of each link the person follows, in place of
  /// following it: the page stays where it is. When it is `nil`, as it is
  /// until the app sets it, the page follows its links itself.
  ///
  /// A link that asks for a new window is handed over too. One to a place
  /// in the same document still scrolls there, and one with a `download`
  /// attribute still downloads.
  var linkFollowed: ((URL) -> Void)? { get set }

  /// A view that renders the page's content. The same page may be asked for
  /// its view more than once; each view shows the same live content.
  var contentView: AnyView { get }

  /// Starts loading the given URL, adding it to this page's history.
  func load(_ url: URL)

  /// Shows `html` as a document whose address is `baseURL`, without fetching
  /// that address. The rest of the page's state follows as for any document,
  /// and what it links to and loads is resolved against `baseURL`.
  ///
  /// It is for a page the app makes for this. What it does to the page's
  /// back and forward history, and what reloading shows, is left open.
  func load(html: String, baseURL: URL)

  /// Loads the current content again.
  func reload()

  /// Stops the navigation in progress, if any.
  func stopLoading()

  /// Goes to the previous entry in this page's history. Does nothing when
  /// ``canGoBack`` is `false`.
  func goBack()

  /// Goes to the next entry in this page's history. Does nothing when
  /// ``canGoForward`` is `false`.
  func goForward()

  /// Finds `text` in the page, ignoring case: highlights every match, makes
  /// one current, and scrolls it into view. The same text again moves the
  /// current match one step in `direction`, wrapping at the ends, as
  /// ``FindResult/moving(from:matchCount:direction:)`` says; new text starts
  /// over. Empty text finds nothing and removes the highlights.
  func find(_ text: String, direction: FindDirection) async -> FindResult

  /// Removes find's highlights and forgets the text, as closing the find
  /// bar does. A selection or scroll position it left stays.
  func endFind()

  /// A picture of part of the page's content, for a thumbnail of the tab:
  /// `region` in the page's CSS pixels, measured from the top-left of the
  /// document as it is laid out now, drawn `width` pixels wide and as tall
  /// as keeps the region's proportions. Works whether or not the page's
  /// content view is on screen. What lies outside the content is clear.
  /// `nil` while there is nothing to draw, or when it cannot be drawn.
  func snapshot(of region: CGRect, width: Double) async -> CGImage?

  /// The document being shown, as HTML, the way the page's scripts have left
  /// it. `nil` before anything has loaded, and for anything that is not an
  /// HTML page: an image, a PDF, plain text, or XML other than XHTML.
  func markup() async -> String?
}
