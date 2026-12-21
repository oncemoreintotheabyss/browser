/// A response as the page's ``ResourceFetching`` answers a streamed fetch: its head, whose
/// `body` is empty, and its body to read a piece at a time.
///
/// https://fetch.spec.whatwg.org/#concept-response
@MainActor
public struct StreamedResourceResponse {
  /// The response, filtered as a script may see it, with no body bytes.
  public var head: ResourceResponse

  /// The response's body.
  public var body: any ResourceBodyReading

  public init(head: ResourceResponse, body: any ResourceBodyReading) {
    self.head = head
    self.body = body
  }
}
