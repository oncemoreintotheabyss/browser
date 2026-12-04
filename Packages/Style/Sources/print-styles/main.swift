import Foundation
import StyleTool

// print-styles: an HTML file in, each element with its computed style out.
// See StyleToolOptions.usage.

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments.isEmpty || arguments.contains("--help") {
  print(StyleToolOptions.usage)
  exit(arguments.isEmpty ? 1 : 0)
}

do {
  let directory = URL(
    filePath: FileManager.default.currentDirectoryPath, directoryHint: .isDirectory)
  let options = try StyleToolOptions(arguments: arguments, relativeTo: directory)
  print(try StylePrinter.output(for: options), terminator: "")
} catch {
  FileHandle.standardError.write(Data("print-styles: \(error)\n".utf8))
  exit(1)
}
