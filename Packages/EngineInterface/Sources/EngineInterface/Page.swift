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

  /// A view that renders the page's content. The same page may be asked for
  /// its view more than once; each view shows the same live content.
  var contentView: AnyView { get }

  /// Starts loading the given URL, adding it to this page's history.
  func load(_ url: URL)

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
}
