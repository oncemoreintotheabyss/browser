public import Foundation
public import Observation

/// A file an engine is saving to disk instead of showing: a response marked
/// as an attachment, a link with a `download` attribute, or a type the
/// engine cannot show.
///
/// The engine names the file with ``DownloadFilename`` and saves it in the
/// folder the page was given, under a name no file there has yet. Its
/// state is observable, as a ``Page``'s is.
@MainActor
public protocol Download: AnyObject, Observable {
  /// The address the file is fetched from.
  var sourceURL: URL { get }

  /// Where the file is being saved, and is once ``state`` is
  /// ``DownloadState/finished``.
  var fileURL: URL { get }

  /// How many bytes have arrived.
  var bytesReceived: Int64 { get }

  /// How many bytes the file has, or `nil` when the server did not say.
  var expectedBytes: Int64? { get }

  var state: DownloadState { get }

  /// Stops a download in progress and removes what was saved of it. Does
  /// nothing otherwise.
  func cancel()

  /// Starts a failed or cancelled download again, from the beginning, to
  /// the same file, or a blocked one for the first time, as the user
  /// chose to keep it. Does nothing otherwise.
  func retry()
}
