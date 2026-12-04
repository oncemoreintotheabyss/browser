/// A first-in, first-out queue that dequeues in constant time.
struct FIFOQueue<Element> {
  private var elements: [Element?] = []
  private var head = 0

  var isEmpty: Bool { head == elements.count }

  mutating func enqueue(_ element: Element) {
    elements.append(element)
  }

  mutating func dequeue() -> Element? {
    guard head < elements.count else { return nil }
    let element = elements[head]
    elements[head] = nil
    head += 1
    if head == elements.count {
      elements.removeAll(keepingCapacity: true)
      head = 0
    } else if head >= 1024, head * 2 >= elements.count {
      // A queue that never drains would otherwise grow without bound.
      elements.removeFirst(head)
      head = 0
    }
    return element
  }
}
