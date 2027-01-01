import Fetch
import Images

/// The stylesheets and images a document has asked for, kept for as long as it is shown.
struct KeptSubresources: Sendable {
  let stylesheets: ArrivingStylesheets
  let images = KeptAnswers<ImageSource, DecodedImage>()

  /// What fetches the document's images.
  let fetcher: any SubresourceFetching

  /// The document's client, which every request carries.
  let client: RequestClient?

  /// When the page stops waiting for its stylesheets, to run its scripts or to be shown.
  let stylesheetDeadline: ContinuousClock.Instant

  /// Stops fetching, as Stop and a new navigation do: what has not arrived is left out.
  func cancel() {
    stylesheets.cancel()
    images.cancel()
  }
}
