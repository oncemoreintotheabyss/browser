[
  NoArgs,
  ArgList(long a, optional DOMString b),
  Ident=Window,
  IdentList=(Window,Worker),
  Wildcard=*,
  String="a string",
  Integer=42,
  Decimal=1.5,
  IntegerList=(1,2,3),
  NamedArgList=Image(unsigned long width, unsigned long height),
  Weird=a b c,
  Nested(a, (b), [c], {d})
]
interface Attributes {
  [CEReactions, Reflect] attribute DOMString title;
};
