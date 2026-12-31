/// The interfaces of the HTML elements that have one of their own here, by local name; any
/// other HTML element is an `HTMLElement`.
///
/// https://html.spec.whatwg.org/multipage/indices.html#element-interfaces
enum HTMLInterfaceNames {
  static let byLocalName = [
    "a": "HTMLAnchorElement",
    "area": "HTMLAreaElement",
    "audio": "HTMLAudioElement",
    "base": "HTMLBaseElement",
    "body": "HTMLBodyElement",
    "button": "HTMLButtonElement",
    "canvas": "HTMLCanvasElement",
    "datalist": "HTMLDataListElement",
    "form": "HTMLFormElement",
    "frameset": "HTMLFrameSetElement",
    "iframe": "HTMLIFrameElement",
    "img": "HTMLImageElement",
    "input": "HTMLInputElement",
    "link": "HTMLLinkElement",
    "meta": "HTMLMetaElement",
    "optgroup": "HTMLOptGroupElement",
    "option": "HTMLOptionElement",
    "script": "HTMLScriptElement",
    "select": "HTMLSelectElement",
    "template": "HTMLTemplateElement",
    "textarea": "HTMLTextAreaElement",
    "video": "HTMLVideoElement",
  ]
}
