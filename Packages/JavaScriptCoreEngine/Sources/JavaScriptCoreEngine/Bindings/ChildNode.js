// The ChildNode and NonDocumentTypeChildNode mixins: CharacterData, DocumentType, and
// Element.
// https://dom.spec.whatwg.org/#interface-childnode
// https://dom.spec.whatwg.org/#interface-nondocumenttypechildnode
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  class ChildNode {
    remove() { native.remove(node(this)); }
    before(...nodes) {
      const parent = this.parentNode;
      if (parent === null) return;
      const inserted = bindings.fragmentOf(parent.ownerDocument ?? parent, nodes);
      parent.insertBefore(inserted, this);
    }
    after(...nodes) {
      const parent = this.parentNode;
      if (parent === null) return;
      const inserted = bindings.fragmentOf(parent.ownerDocument ?? parent, nodes);
      parent.insertBefore(inserted, this.nextSibling);
    }
    replaceWith(...nodes) {
      const parent = this.parentNode;
      if (parent === null) return;
      const inserted = bindings.fragmentOf(parent.ownerDocument ?? parent, nodes);
      parent.replaceChild(inserted, this);
    }
  }

  class NonDocumentTypeChildNode {
    get previousElementSibling() {
      let sibling = this.previousSibling;
      while (sibling !== null && sibling.nodeType !== 1) sibling = sibling.previousSibling;
      return sibling;
    }
    get nextElementSibling() {
      let sibling = this.nextSibling;
      while (sibling !== null && sibling.nodeType !== 1) sibling = sibling.nextSibling;
      return sibling;
    }
  }

  // A document fragment holding `nodes`, strings made text: "convert nodes into a node".
  bindings.fragmentOf = function (document, nodes) {
    const fragment = document.createDocumentFragment();
    fragment.append(...nodes);
    return fragment;
  };

  bindings.ChildNode = ChildNode;
  bindings.NonDocumentTypeChildNode = NonDocumentTypeChildNode;
})
