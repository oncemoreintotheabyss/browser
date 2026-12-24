// CharacterData and the nodes that hold text: Text, CDATASection, Comment, and
// ProcessingInstruction.
// https://dom.spec.whatwg.org/#interface-characterdata
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  function needs(count, name, args) {
    if (args.length < count) throw new TypeError(`${name} needs ${count} arguments`);
  }

  class CharacterData extends bindings.interfaces.Node {
    constructor() { bindings.illegalConstructor(); }

    get data() { return native.data(node(this)); }
    set data(value) { native.setData(node(this), value === null ? "" : String(value)); }
    get length() { return native.data(node(this)).length; }
    appendData(data) { this.data += String(data); }
    // Offsets and counts are `unsigned long`s, in UTF-16 code units.
    // https://dom.spec.whatwg.org/#dom-characterdata-substringdata
    substringData(offset, count) {
      needs(2, "substringData", arguments);
      return native.substringData(node(this), offset >>> 0, count >>> 0);
    }
    insertData(offset, data) {
      needs(2, "insertData", arguments);
      native.replaceData(node(this), offset >>> 0, 0, String(data));
    }
    deleteData(offset, count) {
      needs(2, "deleteData", arguments);
      native.replaceData(node(this), offset >>> 0, count >>> 0, "");
    }
    replaceData(offset, count, data) {
      needs(3, "replaceData", arguments);
      native.replaceData(node(this), offset >>> 0, count >>> 0, String(data));
    }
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

    // https://dom.spec.whatwg.org/#dom-text-splittext
    splitText(offset) {
      needs(1, "splitText", arguments);
      return bindings.wrap(native.splitText(node(this), offset >>> 0));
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
