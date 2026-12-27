import Foundation

/// The curated data of w3c/webref, which a package's `script/bootstrap` fetches pinned to a
/// commit of its `curated` branch: what the web platform's specs define, extracted from them.
/// The lists here read its `ed/` folder, where each spec's file is named after the spec's
/// shortname, such as `css-text` or `html`.
public struct Webref: Sendable {
  /// The suite's folder, which holds `ed/`.
  public var folder: URL

  public init(folder: URL) {
    self.folder = folder
  }

  /// Webref where `script/bootstrap` links it: `Suites/webref`.
  public init(folders: PackageFolders) {
    self.init(folder: folders.suites.appending(path: "webref"))
  }

  var extracts: URL { folder.appending(path: "ed") }

  /// Every spec's file in a folder of `ed/`, by the spec's shortname.
  func specs(in kind: String) throws -> [(spec: String, file: URL)] {
    let kindFolder = extracts.appending(path: kind, directoryHint: .isDirectory)
    let names = try FileManager.default.contentsOfDirectory(
      atPath: kindFolder.path(percentEncoded: false))
    return names.filter { $0.hasSuffix(".json") }
      .sorted()
      .map { (String($0.dropLast(5)), kindFolder.appending(path: $0)) }
  }

  func decode<Value: Decodable>(_ type: Value.Type, from file: URL) throws -> Value {
    try JSONDecoder().decode(type, from: Data(contentsOf: file))
  }
}
