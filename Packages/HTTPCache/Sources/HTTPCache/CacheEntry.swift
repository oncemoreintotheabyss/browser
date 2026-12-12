import Fetch
import Foundation

/// One stored response (RFC 9111 section 3): what it answered, the header fields its `Vary`
/// selects from that request, the response itself with its whole body, and when it was
/// received, for its age.
public struct CacheEntry: Sendable, Codable, Equatable {
  /// A header field as stored: name and value, as `Fetch`'s byte strings.
  public struct Field: Sendable, Codable, Equatable {
    public var name: String
    public var value: String

    public init(name: String, value: String) {
      self.name = name
      self.value = value
    }
  }

  /// Unique to this entry.
  public var id: String
  /// The cache key: the request's method and its URL without the fragment.
  public var primaryKey: String
  /// The request's header fields that the response's `Vary` names (section 4.1), as they were.
  public var selectingHeaders: [Field]
  public var status: Int
  public var statusMessage: String
  public var headers: [Field]
  public var body: [UInt8]
  /// When the request was sent and the response received, by the cache's clock (section
  /// 4.2.3's `request_time` and `response_time`).
  public var requestTime: Date
  public var responseTime: Date
  /// The request's URL without its fragment, for a response with `No-Vary-Search`, whose
  /// primary key leaves the query out; nil for others, whose primary key holds it.
  public var url: String?

  public init(
    id: String,
    primaryKey: String,
    selectingHeaders: [Field],
    status: Int,
    statusMessage: String,
    headers: [Field],
    body: [UInt8],
    requestTime: Date,
    responseTime: Date,
    url: String? = nil
  ) {
    self.url = url
    self.id = id
    self.primaryKey = primaryKey
    self.selectingHeaders = selectingHeaders
    self.status = status
    self.statusMessage = statusMessage
    self.headers = headers
    self.body = body
    self.requestTime = requestTime
    self.responseTime = responseTime
  }

  /// The response's header list.
  var headerList: HeaderList {
    var list = HeaderList()
    for field in headers {
      list.append(name: field.name, value: field.value)
    }
    return list
  }

  /// Roughly how many bytes the entry takes.
  var size: Int {
    body.count + headers.reduce(0) { $0 + $1.name.utf8.count + $1.value.utf8.count }
  }
}
