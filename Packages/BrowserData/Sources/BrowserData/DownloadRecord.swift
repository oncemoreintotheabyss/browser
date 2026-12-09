public import Foundation

/// A download that has ended, as the Downloads window lists it after a
/// relaunch: where it came from, where it was saved, and how it ended.
public struct DownloadRecord: Codable, Equatable, Hashable, Sendable {
  /// How many ended downloads are kept; older ones are dropped.
  public static let keptCount = 100

  public var sourceURL: URL
  public var fileURL: URL
  public var byteCount: Int64

  /// Why it failed, or `nil` when it finished.
  public var failure: String?

  public var endedAt: Date

  public init(sourceURL: URL, fileURL: URL, byteCount: Int64, failure: String?, endedAt: Date) {
    self.sourceURL = sourceURL
    self.fileURL = fileURL
    self.byteCount = byteCount
    self.failure = failure
    self.endedAt = endedAt
  }
}
