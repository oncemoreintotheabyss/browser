import Foundation

/// How an entry is written to and read from the disk store. The body is coded as `Data`, one
/// block of bytes: as `[UInt8]` it would be one number per byte, and reading a page of a
/// megabyte back took seconds.
extension CacheEntry {
  private enum CodingKeys: String, CodingKey {
    case body
    case headers
    case id
    case primaryKey
    case requestTime
    case responseTime
    case selectingHeaders
    case status
    case statusMessage
    case url
  }

  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self.init(
      id: try container.decode(String.self, forKey: .id),
      primaryKey: try container.decode(String.self, forKey: .primaryKey),
      selectingHeaders: try container.decode([Field].self, forKey: .selectingHeaders),
      status: try container.decode(Int.self, forKey: .status),
      statusMessage: try container.decode(String.self, forKey: .statusMessage),
      headers: try container.decode([Field].self, forKey: .headers),
      body: [UInt8](try container.decode(Data.self, forKey: .body)),
      requestTime: try container.decode(Date.self, forKey: .requestTime),
      responseTime: try container.decode(Date.self, forKey: .responseTime),
      url: try container.decodeIfPresent(String.self, forKey: .url)
    )
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(id, forKey: .id)
    try container.encode(primaryKey, forKey: .primaryKey)
    try container.encode(selectingHeaders, forKey: .selectingHeaders)
    try container.encode(status, forKey: .status)
    try container.encode(statusMessage, forKey: .statusMessage)
    try container.encode(headers, forKey: .headers)
    try container.encode(Data(body), forKey: .body)
    try container.encode(requestTime, forKey: .requestTime)
    try container.encode(responseTime, forKey: .responseTime)
    try container.encodeIfPresent(url, forKey: .url)
  }
}
