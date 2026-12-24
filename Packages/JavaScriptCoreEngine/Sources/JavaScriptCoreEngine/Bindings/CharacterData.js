// CharacterData and the nodes that hold text: Text, CDATASection, Comment, and
// ProcessingInstruction.
// https://dom.spec.whatwg.org/#interface-characterdata
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  class CharacterData extends bindings.interfaces.Node {
    constructor() { bindings.illegalConstructor(); }

    get data() { return native.data(node(this)); }
    set data(value) { native.setData(node(this), value === null ? "" : String(value)); }
    get length() { return native.data(node(this)).length; }
    appendData(data) { this.data += String(data); }
  }
  bindings.mixin(CharacterData, bindings.ChildNode);
  bindings.mixin(CharacterData, bindings.NonDocumentTypeChildNode);

  // The window's document, which a constructed node belongs to.
  const windowDocument = () => native.document();

  class Text extends CharacterData {
    // A new text node in the window's document; the wrapper is made here, since the
    // constructors above it are illegal.
    // https://dom.spec.whatwg.org/#dom-text-text
    constructor(data = "") {
      const handle = native.createTextNode(windowDocument(), String(data));
      return bindings.makeWrapper(new.target.prototype, handle);
    }

    get wholeText() {
      let first = this;
      while (first.previousSibling !== null && first.previousSibling.nodeType === 3) {
        first = first.previousSibling;
      }
      let text = "";
      for (let current = first; current !== null && current.nodeType === 3; current = current.nextSibling) {
        text += current.data;
      }
      return text;
    }
  }

  class CDATASection extends Text {
    constructor() { bindings.illegalConstructor(); }
  }

  class Comment extends CharacterData {
    // https://dom.spec.whatwg.org/#dom-comment-comment
    constructor(data = "") {
      const handle = native.createComment(windowDocument(), String(data));
      return bindings.makeWrapper(new.target.prototype, handle);
    }
  }

  class ProcessingInstruction extends CharacterData {
    constructor() { bindings.illegalConstructor(); }

    get target() { return native.nodeName(node(this)); }
  }

  bindings.expose("CharacterData", CharacterData);
  bindings.expose("Text", Text);
  bindings.expose("CDATASection", CDATASection);
  bindings.expose("Comment", Comment);
  bindings.expose("ProcessingInstruction", ProcessingInstruction);
})
