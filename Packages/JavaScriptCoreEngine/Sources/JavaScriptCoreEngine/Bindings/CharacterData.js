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

  class Text extends CharacterData {
    constructor() { bindings.illegalConstructor(); }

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
    constructor() { bindings.illegalConstructor(); }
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
