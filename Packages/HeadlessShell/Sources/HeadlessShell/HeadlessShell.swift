import DocumentLoader
import Foundation
import WebURL

/// The command-line entry point: loads an HTML file, a URL, or standard input through the
/// `DocumentLoader`, parses it into the DOM, and prints the tree. Run `HeadlessShell --help`
/// for the options.
@main
enum HeadlessShell {
  static func main() async {
    let options: Options
    do {
      options = try Options(arguments: Array(CommandLine.arguments.dropFirst()))
    } catch {
      fail("HeadlessShell: \(error.message)\n\n\(Options.usage)", status: 64)
    }
    if options.isShowingHelp {
      print(Options.usage)
      return
    }
    do {
      let (response, isLocal) = try await readInput(at: options.inputPath)
      let output = try TreeDump(options: options).render(response, isLocal: isLocal)
      FileHandle.standardOutput.write(Data(output.utf8))
    } catch {
      fail("HeadlessShell: \(error.message)", status: status(for: error))
    }
  }

  /// The bytes to parse: standard input when there is no argument or it is `-`, otherwise the
  /// file or URL it names, read or fetched by the loader. Standard input is local, and its
  /// document's URL is `about:blank`, as for a document made without one.
  static func readInput(
    at argument: String?
  ) async throws(LoadingError) -> (response: TransportResponse, isLocal: Bool) {
    guard let argument, argument != "-" else {
      let body = FileHandle.standardInput.readDataToEndOfFile()
      guard let blank = WebURL("about:blank") else { throw .unsupportedScheme("about") }
      return (TransportResponse(url: blank, contentType: nil, body: Array(body)), true)
    }
    let directory = URL(
      filePath: FileManager.default.currentDirectoryPath, directoryHint: .isDirectory)
    guard let url = InputURL.url(for: argument, in: directory) else {
      throw .unreadableFile(path: argument)
    }
    let response = try await DocumentLoader().response(for: url)
    return (response, url.scheme == "file")
  }

  /// `sysexits.h`: 66 for input that cannot be read, 69 for a network failure, 65 for input
  /// that is not HTML, 64 for a URL scheme that cannot be loaded.
  static func status(for error: LoadingError) -> Int32 {
    switch error {
    case .transportFailed: 69
    case .unreadableFile: 66
    case .unsupportedMIMEType: 65
    case .unsupportedScheme: 64
    }
  }

  private static func fail(_ message: String, status: Int32) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(status)
  }
}
