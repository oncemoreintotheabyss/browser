import DisplayList
import Foundation
import RenderPage

// render-page: a page in, as the output of one stage of the rendering
// pipeline, and a PNG of it out. See RenderOptions.usage.

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments.isEmpty || arguments.contains("--help") {
  print(RenderOptions.usage)
  exit(arguments.isEmpty ? 1 : 0)
}

do {
  let options = try RenderOptions(arguments: arguments)
  let pipeline = PagePipeline(
    viewport: Size(width: options.width, height: options.height),
    scale: options.scale
  )
  try await pipeline.png(of: options.input).write(to: options.output)
} catch {
  FileHandle.standardError.write(Data("render-page: \(error)\n".utf8))
  exit(1)
}
