// HTMLTemplateElement: its `content`, the template contents the DOM keeps for every HTML
// `template`, a DocumentFragment in the document's inert template document.
// https://html.spec.whatwg.org/multipage/scripting.html#the-template-element
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  class HTMLTemplateElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    // https://html.spec.whatwg.org/multipage/scripting.html#dom-template-content
    get content() { return bindings.wrap(native.templateContents(node(this))); }
  }
  bindings.expose("HTMLTemplateElement", HTMLTemplateElement);
})
