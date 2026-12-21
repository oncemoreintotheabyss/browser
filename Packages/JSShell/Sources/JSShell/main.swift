// JSShell: run a JavaScript file, or read and evaluate lines in a REPL.
//
//   JSShell            a REPL; each line runs in the same realm
//   JSShell file.js    run the file; exit 1 if it throws

import Foundation

func runFile(_ path: String) -> Int32 {
  guard let source = try? String(contentsOfFile: path, encoding: .utf8) else {
    FileHandle.standardError.write(Data("JSShell: cannot read \(path)\n".utf8))
    return 2
  }
  var shell = Shell { print($0) }
  var status: Int32 = 0
  if case .error(let message) = shell.evaluate(source) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    status = 1
  }
  if let message = shell.runPendingJobs() {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    status = 1
  }
  return status
}

func runREPL() {
  var shell = Shell { print($0) }
  var pending = ""
  while true {
    print(pending.isEmpty ? "> " : "... ", terminator: "")
    fflush(stdout)
    guard let line = readLine() else { break }
    pending += pending.isEmpty ? line : "\n" + line
    switch shell.evaluate(pending) {
    case .incomplete: continue
    case .value(let text): print(text)
    case .error(let message): print(message)
    }
    if let message = shell.runPendingJobs() { print(message) }
    pending = ""
  }
}

let arguments = CommandLine.arguments.dropFirst()
if let path = arguments.first {
  exit(runFile(path))
}
runREPL()
