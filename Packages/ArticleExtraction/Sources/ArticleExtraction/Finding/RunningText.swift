import DOM

/// The text of every block in a page's body, measured in one walk.
struct RunningText {
  private var measures: [NodeID: TextMeasure] = [:]

  /// Every run of text that was counted, in order.
  private(set) var runs: [Run] = []

  /// The measure of a block. A part that is not counted, and an element inside a line of
  /// text, have an empty one.
  subscript(node: NodeID) -> TextMeasure { measures[node] ?? TextMeasure() }

  /// Whether `node` is a block whose text was counted.
  func isCounted(_ node: NodeID) -> Bool { measures[node] != nil }

  /// Measures the blocks in `body`, leaving out what is never the article. A run of text
  /// counts as running text from `sentenceLength` characters.
  init(
    of body: NodeID, in dom: DOMTree, sentenceLength: Int = TextMeasure.sentenceLength
  ) {
    var walk = Walk(sentenceLength: sentenceLength, blocks: [Block(node: body)])
    // An explicit stack rather than recursion: markup can nest deeper than the call stack.
    var steps = dom.children(of: body).reversed().map(Step.enter)
    while let step = steps.popLast() {
      switch step {
      case .enter(let node): steps += walk.enter(node, in: dom)
      case .leaveBlock: measures.merge([walk.leaveBlock()]) { $1 }
      case .leaveLink: walk.linkDepth -= 1
      }
    }
    measures.merge([walk.leaveBlock()]) { $1 }
    runs = walk.runs
  }

  /// A run of text, and the block it stands in.
  struct Run {
    let block: NodeID
    let measure: TextMeasure
  }

  private enum Step {
    case enter(NodeID)
    case leaveBlock
    case leaveLink
  }

  private struct Block {
    let node: NodeID
    var measure = TextMeasure()
    var run = TextRun()
  }

  private struct Walk {
    let sentenceLength: Int
    var blocks: [Block]
    var linkDepth = 0
    var runs: [Run] = []

    /// Takes in `node`, and gives the steps for what is in it and for leaving it.
    mutating func enter(_ node: NodeID, in dom: DOMTree) -> [Step] {
      if dom.kind(of: node).isText {
        blocks[blocks.count - 1].run.add(
          dom.textContent(of: node) ?? "", isLinked: linkDepth > 0)
        return []
      }
      guard dom.kind(of: node) == .element, !dom.isNeverArticle(node),
        !dom.isFallback(node)
      else { return [] }
      let children = dom.children(of: node).reversed().map(Step.enter)
      if dom.localName(of: node) == "br" {
        blocks[blocks.count - 1].run.addLineBreak()
        return []
      }
      if !dom.isInlineText(node) {
        endRun()
        blocks.append(Block(node: node))
        return [.leaveBlock] + children
      }
      guard dom.isLinkElsewhere(node) else { return children }
      linkDepth += 1
      return [.leaveLink] + children
    }

    /// Ends the innermost block, whose text counts for the block around it too.
    mutating func leaveBlock() -> (NodeID, TextMeasure) {
      endRun()
      let block = blocks.removeLast()
      if !blocks.isEmpty { blocks[blocks.count - 1].measure += block.measure }
      return (block.node, block.measure)
    }

    private mutating func endRun() {
      let last = blocks.count - 1
      guard blocks[last].run.length > 0 else { return }
      var measure = TextMeasure()
      measure.add(blocks[last].run, sentenceLength: sentenceLength)
      blocks[last].measure += measure
      runs.append(Run(block: blocks[last].node, measure: measure))
      blocks[last].run = TextRun()
    }
  }
}
