/// One end of a selection, in document order, as a touch handle moves it.
enum SelectionEnd: Sendable, Equatable {
  case start
  case end
}
