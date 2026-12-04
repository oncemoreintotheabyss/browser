[Global=Window, Exposed=Window]
interface Window {
};

[Exposed=Window]
interface EventTarget {
  undefined addEventListener(DOMString type);
};

[Exposed=Window]
interface Node : EventTarget {
  readonly attribute DOMString nodeName;
};

[SecureContext]
partial interface Node {
  undefined normalize();
};

interface mixin ParentNode {
  readonly attribute unsigned long childElementCount;
};

partial interface mixin ParentNode {
  undefined append(Node node);
};

interface mixin ChildNode {
  undefined remove();
};

Node includes ParentNode;
Node includes ChildNode;
Node includes ParentNode;

[Exposed=Window]
interface Element : Node {
  attribute DOMString id;
};

Element includes ChildNode;

partial interface Missing {
  undefined nothing();
};

Node includes NotAMixin;

NotAnInterface includes ChildNode;

[Exposed=Window]
interface Node {
};

dictionary Options {
  boolean a = false;
};

partial dictionary Options {
  boolean b = true;
};
