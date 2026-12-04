[Exposed=Window]
interface Node : EventTarget {
  readonly attribute unsigned short nodeType;
};

partial interface Node {
  undefined normalize();
};

interface mixin ParentNode {
  readonly attribute unsigned long childElementCount;
};

partial interface mixin ParentNode {
  const short ZERO = 0;
};

Node includes ParentNode;

callback interface NodeFilter {
  const unsigned short FILTER_ACCEPT = 1;
  unsigned short acceptNode(Node node);
};

[Exposed=*]
namespace console {
  undefined log(any... data);
  readonly attribute long count;
  const long LIMIT = 3;
};

partial namespace console {
  undefined clear();
};
