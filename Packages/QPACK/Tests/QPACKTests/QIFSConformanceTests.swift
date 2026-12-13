import ConformanceRunner
import Foundation
import HPACK
import QPACK
import Testing

/// qpackers/qifs: every file each encoder wrote for the QPACK-06 interop, decoded with the
/// table capacity and blocked-stream limit its name gives, each stream's header list compared
/// with the list of that number in its QIF file.
@Suite struct QIFSConformanceTests {
  static func encoderFolders() throws -> [URL] {
    // qpack-06 is a symbolic link in the suite.
    let root = try Paths.suite().appending(path: "encoded/qpack-06").resolvingSymlinksInPath()
    return try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
      .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
      // `examples` holds the draft's example streams, numbered 4, 8, and 12, and its QIF does
      // not hold what they encode (`www.ietf.org` for the draft's `www.example.com`).
      .filter { $0.lastPathComponent != "examples" }
      .sorted { $0.lastPathComponent < $1.lastPathComponent }
  }

  /// One row, "qifs", adding up a result per encoder's folder, under ConformanceRunner's ratchet
  /// with its expected failures in `Tests/ExpectedFailures/qifs/encoded/qpack-06/<folder>.txt`.
  @Test func decodesWhatEveryEncoderWrote() async throws {
    let folders = try Self.encoderFolders()
    #expect(folders.count >= 5)
    // Each QIF is read once, not once per encoded file.
    let qifs = try Paths.suite().appending(path: "qifs")
    var lists: [String: [[HPACKHeaderField]]] = [:]
    for file in try FileManager.default.contentsOfDirectory(
      at: qifs, includingPropertiesForKeys: nil)
    {
      lists[file.deletingPathExtension().lastPathComponent] = try QIF.lists(file)
    }
    for folder in folders {
      let ratchet = Ratchet(
        row: ReportRow(
          name: "qifs", area: .networking, suite: "qifs",
          path: "encoded/qpack-06/\(folder.lastPathComponent)"))
      try await ratchet.run(InteropFiles(folder: ratchet.upstream)) { file in
        try Self.outcome(of: file.input, lists: lists)
      }
    }
  }

  /// Whether every header list in the file decodes to its QIF list.
  static func outcome(of file: URL, lists: [String: [[HPACKHeaderField]]] = [:]) throws -> Outcome {
    let parts = file.lastPathComponent.components(separatedBy: ".out.")
    let numbers = parts[1].split(separator: ".").compactMap { Int($0) }
    guard numbers.count == 3 else {
      return .error("the name does not give a capacity, a blocked-stream limit, and a mode")
    }
    let name = parts[0] == "examples" ? "draft-examples" : parts[0]
    let expected = try lists[name] ?? QIF.lists(Paths.suite().appending(path: "qifs/\(name).qif"))
    var decoder = QPACKDecoder(maximumTableCapacity: numbers[0], maximumBlockedStreams: numbers[1])
    var decoded: [UInt64: [HPACKHeaderField]] = [:]
    // The interop starts with the table at its maximum capacity, without saying so.
    _ = try? decoder.receiveEncoderStream(InteropFile.setCapacity(numbers[0]))
    do {
      for record in try InteropFile.records(file) {
        if record.streamID == 0 {
          for section in try decoder.receiveEncoderStream(record.data) {
            decoded[section.streamID] = section.fields
          }
        } else if let fields = try decoder.decode(record.data, streamID: record.streamID) {
          decoded[record.streamID] = fields
        }
      }
    } catch {
      return .fail(expected: "every stream decodes", actual: "\(error)")
    }
    // A stream that never decoded is nil, so it differs even from an empty list.
    let actual = expected.indices.map { decoded[UInt64($0 + 1)] }
    return .comparing(expected: expected.map(Optional.some), actual: actual)
  }

  /// Every QIF header list, encoded by this encoder and decoded by a decoder without a table.
  @Test func roundTripsEveryList() throws {
    let folder = try Paths.suite().appending(path: "qifs")
    for file in try FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: nil)
    {
      var decoder = QPACKDecoder()
      for (offset, list) in try QIF.lists(file).enumerated() {
        let block = QPACKEncoder().encode(list)
        #expect(
          try decoder.decode(block, streamID: UInt64(offset)) == list,
          "\(file.lastPathComponent) #\(offset)")
      }
    }
  }
}
