import DOM

extension Page {
  /// Gives every picture in `article` its real address, for pages that load their pictures
  /// with a script when a reader scrolls to them, and takes out those that show nothing.
  mutating func restoreImages(in article: NodeID) {
    for element in elements(namedOneOf: ["noscript"], in: article) {
      restoreImages(fromNoscript: element)
    }
    for element in elements(namedOneOf: ["img", "source"], in: article) {
      restoreAddress(of: element)
    }
    for image in elements(namedOneOf: ["img"], in: article) where showsNothing(image) {
      tree.dom.remove(image)
    }
  }

  /// Puts the pictures of a `noscript` in the place of those beside it that they stand for:
  /// one that waits for a script, and a small or blurred copy. Without one, they take the
  /// place of the `noscript`.
  private mutating func restoreImages(fromNoscript noscript: NodeID) {
    let images = elements(namedOneOf: ["img"], in: noscript)
    guard !images.isEmpty else {
      tree.dom.remove(noscript)
      return
    }
    let replaced = copies(of: images, around: noscript)
    guard let first = replaced.first else {
      unwrap(noscript)
      return
    }
    // The caption, link, or figure around the picture it replaces stays.
    for image in images { insert(image, before: first) }
    for image in replaced { tree.dom.remove(image) }
    tree.dom.remove(noscript)
  }

  /// The pictures around `noscript` that its own `images` stand for.
  private func copies(of images: [NodeID], around noscript: NodeID) -> [NodeID] {
    guard let parent = tree.dom.parent(of: noscript) else { return [] }
    let names = Set(images.compactMap { address(of: $0)?.fileName })
    let waiting = [
      tree.dom.previousElementSibling(of: noscript), tree.dom.nextElementSibling(of: noscript),
    ]
    .compactMap { onlyImage(in: $0) }.filter(isWaiting)
    return elements(namedOneOf: ["img"], in: parent).filter { image in
      guard !images.contains(image) else { return false }
      return waiting.contains(image)
        || address(of: image).map { names.contains($0.fileName) } ?? false
    }
  }

  private func onlyImage(in element: NodeID?) -> NodeID? {
    guard let element else { return nil }
    if tree.dom.isElement(element, namedOneOf: ["img"]) { return element }
    let images = elements(namedOneOf: ["img"], in: element)
    return images.count == 1 ? images[0] : nil
  }

  private func address(of image: NodeID) -> ImageAddress? {
    ImageAddress(tree.dom.attribute("src", of: image))
  }

  private func isWaiting(_ image: NodeID) -> Bool {
    (address(of: image)?.isPlaceholder ?? true)
      && tree.dom.attribute("srcset", of: image)?.nonEmptyText == nil
  }

  /// Takes the address of a picture from the attributes where its script looks for it.
  private mutating func restoreAddress(of element: NodeID) {
    let attributes = LazyImageAttributes(tree.dom.attributes(of: element))
    if let list = attributes.sourceSet { setAttribute("srcset", to: list, of: element) }
    guard tree.dom.isElement(element, namedOneOf: ["img"]) else { return }
    if let source = attributes.address { setAttribute("src", to: source, of: element) }
    guard address(of: element)?.isPlaceholder ?? true,
      let list = tree.dom.attribute("srcset", of: element),
      let largest = SourceSet(parsing: list).largest
    else { return }
    setAttribute("src", to: largest.address, of: element)
  }

  private mutating func setAttribute(_ name: String, to value: String, of element: NodeID) {
    _ = try? tree.dom.setAttribute(name, value, on: element)
  }

  /// Whether `image` has no address, or is a pixel that counts visitors.
  private func showsNothing(_ image: NodeID) -> Bool {
    let isPixel = ["height", "width"].contains { name in
      ["0", "1"].contains(tree.dom.attribute(name, of: image)?.nonEmptyText)
    }
    if isPixel { return true }
    let parent = tree.dom.parent(of: image)
    let isInPicture = parent.map { tree.dom.isElement($0, namedOneOf: ["picture"]) } ?? false
    return address(of: image) == nil && !isInPicture
  }
}
