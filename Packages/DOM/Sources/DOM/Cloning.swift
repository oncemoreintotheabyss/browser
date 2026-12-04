/// A `template` that was copied with its subtree and whose template contents
/// still have to be copied.
private struct TemplateCopy {
  let original: NodeID
  let copy: NodeID
}

extension DOMTree {
  /// Copies `node`, as `Node.cloneNode()` does. The copy has no parent and the
  /// same node document as `node`; with `subtree` it also has copies of all of
  /// `node`'s descendants. A copy of a document is a new document, and is the
  /// node document of the descendants copied with it.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-clonenode
  public mutating func clone(_ node: NodeID, subtree: Bool = false) -> NodeID {
    cloneUnchecked(node, into: nodeDocument(of: node), subtree: subtree)
  }

  /// Copies `node` for `document`, as `Document.importNode()` does. See
  /// ``clone(_:subtree:)``.
  ///
  /// Throws `notSupported` when `node` is a document.
  ///
  /// https://dom.spec.whatwg.org/#dom-document-importnode
  public mutating func importNode(
    _ node: NodeID,
    into document: NodeID,
    subtree: Bool = false
  ) throws(DOMError) -> NodeID {
    guard kind(of: node) != .document else { throw .notSupported }
    return cloneUnchecked(node, into: document, subtree: subtree)
  }

  /// Walks the subtree with a loop rather than recursion: scripts can nest
  /// nodes far deeper than the stack is. Template contents, which the HTML
  /// standard's cloning steps copy, wait on a list for the same reason.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-clone
  private mutating func cloneUnchecked(
    _ node: NodeID,
    into document: NodeID,
    subtree: Bool
  ) -> NodeID {
    var templates: [TemplateCopy] = []
    let copy = cloneSubtree(node, into: document, subtree: subtree, templates: &templates)
    while let template = templates.popLast() {
      copyTemplateContents(of: template, templates: &templates)
    }
    return copy
  }

  /// The cloning steps for `template` elements: copies of the children of the
  /// original's template contents go into the copy's.
  ///
  /// https://html.spec.whatwg.org/multipage/scripting.html#template-clone-steps
  private mutating func copyTemplateContents(
    of template: TemplateCopy,
    templates: inout [TemplateCopy]
  ) {
    guard let contents = templateContents(of: template.original),
      let copyContents = templateContents(of: template.copy)
    else { return }
    let document = nodeDocument(of: copyContents)
    for child in children(of: contents) {
      let childCopy = cloneSubtree(child, into: document, subtree: true, templates: &templates)
      link(childCopy, into: copyContents, before: nil)
    }
  }

  /// Copies `node`, and its descendants with `subtree`, without their template
  /// contents. Each template copied with `subtree` is added to `templates`.
  private mutating func cloneSubtree(
    _ node: NodeID,
    into document: NodeID,
    subtree: Bool,
    templates: inout [TemplateCopy]
  ) -> NodeID {
    let copy = cloneSingleNode(node, into: document)
    guard subtree else { return copy }
    noteTemplate(node, copiedAs: copy, in: &templates)
    let document = kind(of: node) == .document ? copy : document
    var link = row(of: node).firstChild
    var parentCopy = copy
    while link != NodeID.noRow {
      let original = self.node(atRow: link)
      let childCopy = cloneSingleNode(original, into: document)
      noteTemplate(original, copiedAs: childCopy, in: &templates)
      // The copy of a valid tree is a valid tree, so "append" cannot fail here.
      self.link(childCopy, into: parentCopy, before: nil)
      let firstChild = rows[Int(link)].firstChild
      if firstChild != NodeID.noRow {
        link = firstChild
        parentCopy = childCopy
        continue
      }
      while link != node.row, rows[Int(link)].nextSibling == NodeID.noRow {
        link = rows[Int(link)].parent
        parentCopy = parent(of: parentCopy) ?? copy
      }
      link = link == node.row ? NodeID.noRow : rows[Int(link)].nextSibling
    }
    return copy
  }

  private func noteTemplate(
    _ original: NodeID,
    copiedAs copy: NodeID,
    in templates: inout [TemplateCopy]
  ) {
    guard row(of: original).hasTemplateContents else { return }
    templates.append(TemplateCopy(original: original, copy: copy))
  }

  /// https://dom.spec.whatwg.org/#clone-a-single-node
  private mutating func cloneSingleNode(_ node: NodeID, into document: NodeID) -> NodeID {
    let row = self.row(of: node)
    switch row.kind {
    case .cdataSection, .comment, .text:
      return addCharacterData(
        kind: row.kind,
        data: characterData[Int(row.payload)],
        document: document
      )
    case .document:
      return addDocument(documents[Int(row.payload)].copied)
    case .documentFragment:
      return createDocumentFragment(in: document)
    case .documentType:
      let record = documentTypes[Int(row.payload)]
      return createDocumentType(
        name: record.name,
        publicID: record.publicID,
        systemID: record.systemID,
        in: document
      )
    case .element:
      let original = elements[Int(row.payload)]
      let copy = addElement(
        ElementRecord(
          namespace: original.namespace,
          prefix: original.prefix,
          localName: original.localName
        ),
        document: document
      )
      let copyPayload = Int(rows[Int(copy.row)].payload)
      // By index: holding a slice of the slots while appending to them would
      // copy the whole array.
      for index in 0..<Int(original.attributeCount) {
        let attribute = attributeSlot(index, ofElementAt: Int(row.payload))
        appendAttributeSlot(attribute, toElementAt: copyPayload)
      }
      if row.hasTemplateContents { establishTemplateContents(of: copy) }
      indexID(ofCopy: copy)
      return copy
    case .processingInstruction:
      return addProcessingInstruction(
        target: processingInstructionTargets[node.row] ?? "",
        data: characterData[Int(row.payload)],
        document: document
      )
    }
  }
}
