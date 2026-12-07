import EngineInterface
import WebKit

extension WebKitPage {
  func find(_ text: String, direction: FindDirection) async -> FindResult {
    let isSameSearch = text == findText && findResult != .none
    let current = isSameSearch ? findResult.currentMatch : nil
    findText = text
    let count = await callFindScript(WebKitFindScript.highlightAll, ["text": text]) as? Int ?? 0
    findResult = FindResult.moving(from: current, matchCount: count, direction: direction)
    if let index = findResult.currentMatch {
      _ = await callFindScript(WebKitFindScript.showMatch, ["text": text, "index": index])
    }
    return findResult
  }

  func endFind() {
    findText = ""
    findResult = .none
    Task { _ = await callFindScript(WebKitFindScript.clear, [:]) }
  }
}
