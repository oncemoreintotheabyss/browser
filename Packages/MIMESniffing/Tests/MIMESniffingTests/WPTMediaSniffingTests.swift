import Foundation
import Testing

@testable import MIMESniffing

/// web-platform-tests' `mimesniff/media/media-sniff.window.js`: each of seven audio files is
/// served with each of six `Content-Type` values (wptserve's `pipe=header(Content-Type,...)`,
/// which sends an empty value for the empty one), and an `<audio>` element must load it. Here
/// that is the rules for sniffing audio and video specifically (MIME Sniffing section 8.6):
/// with the resource's bytes and the supplied type extracted from that `Content-Type`, the
/// computed type must be an audio or video type.
@Suite struct WPTMediaSniffingTests {
  static let upstreamFile = "mimesniff/media/media-sniff.window.js"

  static let vectors = [
    "mp3-raw.mp3",
    "mp3-with-id3.mp3",
    "flac.flac",
    "ogg.ogg",
    "mp4.mp4",
    "wav.wav",
    "webm.webm",
  ]

  static let contentTypes = [
    "",
    "bogus/mime",
    "application/octet-stream",
    "text/html",
    "audio/ogg; codec=vorbis",
    "application/pdf",
  ]

  @Test func audioElementLoads() throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for vector in Self.vectors {
      let resource = Ratchet.suites.appending(path: "wpt/mimesniff/media/resources/\(vector)")
      let bytes = try Data(contentsOf: resource)
      for contentType in Self.contentTypes {
        let supplied = MIMEType.extract(fromContentType: contentType)
        let computed = MIMETypeSniffer().audioOrVideoMIMEType(of: bytes, supplied: supplied)
        outcomes.append(
          (
            name: "\(vector) loads when served with Content-Type \(contentType)",
            passed: computed?.isAudioOrVideo ?? false
          ))
      }
    }
    #expect(WPTNotRunYetTests.filesRun.contains(Self.upstreamFile))
    let upstreamTotal = try WPTNotRunYetTests.upstreamTotal(of: Self.upstreamFile)
    try Ratchet(upstreamPath: "wpt/\(Self.upstreamFile)", upstreamTotal: upstreamTotal)
      .check(outcomes)
  }
}
