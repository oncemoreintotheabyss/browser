import Synchronization

/// The analyses of the paragraphs a measurer has broken into lines, so a
/// paragraph measured again (at another width, as a resized window asks,
/// or for its intrinsic widths) is not shaped again.
///
/// Emptied when full, so that it cannot grow without bound. An analysis
/// is made outside the lock; two threads asking for the same new paragraph
/// at once may both make it.
final class ParagraphAnalysisCache: Sendable {
  private let capacity: Int
  private let analyses = Mutex<[Paragraph: ParagraphAnalysis?]>([:])

  init(capacity: Int = 4096) {
    self.capacity = capacity
  }

  /// The paragraph's analysis, made with `make` if it is not known yet.
  func analysis(
    of paragraph: Paragraph,
    making make: (Paragraph) -> ParagraphAnalysis?
  ) -> ParagraphAnalysis? {
    if let known = analyses.withLock({ $0[paragraph] }) {
      return known
    }
    let made = make(paragraph)
    analyses.withLock { analyses in
      if analyses.count >= capacity {
        analyses.removeAll(keepingCapacity: true)
      }
      analyses[paragraph] = made
    }
    return made
  }
}
