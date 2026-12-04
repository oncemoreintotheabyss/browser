import Foundation

/// The command-line entry point: reads an HTML file or standard input, parses it into the
/// DOM, and prints the tree. Run `HeadlessShell --help` for the options.
@main
enum HeadlessShell {
  static func main() {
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
    guard let html = readInput(at: options.inputPath) else {
      fail("HeadlessShell: cannot read \(options.inputPath ?? "standard input")", status: 66)
    }
    FileHandle.standardOutput.write(Data(TreeDump(options: options).render(html).utf8))
  }

  /// The input as text. Bytes are decoded as UTF-8 with malformed sequences replaced and a
  /// UTF-8 byte order mark dropped; the encoding sniffing algorithm is not applied yet.
  static func readInput(at path: String?) -> String? {
    let data: Data?
    if let path, path != "-" {
      data = FileManager.default.contents(atPath: path)
    } else {
      data = FileHandle.standardInput.readDataToEndOfFile()
    }
    guard let data else { return nil }
    let byteOrderMark: [UInt8] = [0xEF, 0xBB, 0xBF]
    let bytes = data.starts(with: byteOrderMark) ? data.dropFirst(3) : data[...]
    return String(decoding: bytes, as: UTF8.self)
  }

  private static func fail(_ message: String, status: Int32) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(status)
  }
}
