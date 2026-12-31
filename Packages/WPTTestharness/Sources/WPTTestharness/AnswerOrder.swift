/// Holds the answers of a page's navigations until every earlier one's has come, so that the
/// documents load in the order they were asked for, whichever the network answers first. The
/// requests themselves all go out at once.
///
/// No browser promises this order. It is here so that a page whose result depends on it gives
/// the same result on every run.
@MainActor
final class AnswerOrder {
  /// A request's place in the order.
  final class Place {
    fileprivate var deliver: (@MainActor () -> Void)?
  }

  /// How long an answer waits for the ones before it, in real time; nil for as long as they
  /// take.
  private let limit: Duration?
  private var places: [Place] = []

  init(limit: Duration? = nil) {
    self.limit = limit
  }

  /// The place after every request made so far.
  func next() -> Place {
    let place = Place()
    places.append(place)
    return place
  }

  /// Delivers the answer at `place` once the ones before it are delivered, or at once when it
  /// came so late that it lost its place.
  func answer(_ place: Place, deliver: @escaping @MainActor () -> Void) {
    guard places.contains(where: { $0 === place }) else { return deliver() }
    place.deliver = deliver
    deliverInOrder()
    guard let limit, places.contains(where: { $0 === place }) else { return }
    Task { @MainActor [weak self] in
      try? await Task.sleep(for: limit)
      self?.stopHolding(place)
    }
  }

  /// Delivers from the first answer up to the first that has not come.
  private func deliverInOrder() {
    while let deliver = places.first?.deliver {
      places.removeFirst()
      deliver()
    }
  }

  /// Takes the unanswered requests before `place` out of the order, so its answer goes ahead.
  private func stopHolding(_ place: Place) {
    guard let index = places.firstIndex(where: { $0 === place }) else { return }
    places = places[..<index].filter { $0.deliver != nil } + places[index...]
    deliverInOrder()
  }
}
