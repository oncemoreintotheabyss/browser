[Global=Window, Exposed=Window]
interface Window {
};

[Exposed=Window]
interface Node {
};

[Exposed=Window]
interface Event {
};

dictionary Options {
};

dictionary RequiredOptions {
  required long a;
};

// The example of https://webidl.spec.whatwg.org/#dfn-effective-overload-set: valid.
[Exposed=Window]
interface A {
  undefined f(DOMString a);
  undefined f(Node a, DOMString b, double... c);
  undefined f();
  undefined f(Event a, DOMString b, optional DOMString c, double... d);
};

[Exposed=Window]
interface B {
  // DOMString and USVString are not distinguishable.
  undefined f(DOMString x);
  undefined f(USVString x);
  // The example of https://webidl.spec.whatwg.org/#dfn-distinguishing-argument-index.
  undefined g(DOMString w);
  undefined g(long w, double x, Node y, Node z);
  undefined g(double w, double x, DOMString y, Node z);
  // bigint and a numeric type at the distinguishing index.
  undefined h(bigint x);
  undefined h(long x);
  // Promises and not.
  Promise<undefined> p();
  undefined p(long x);
  constructor(long x);
  constructor(double x);
  undefined across(DOMString x);
};

partial interface B {
  undefined across(long x);
};

[Exposed=Window]
interface B2 {
  undefined across(DOMString x);
};

[Exposed=Window]
interface Dictionaries {
  undefined last(Options options);
  undefined optionalOnly(optional Options options);
  undefined defaulted(optional Options options = {});
  undefined requiredMembers(RequiredOptions options);
  undefined followed(Options options, long x);
  undefined union((Options or long) value);
  undefined defaults(optional long a = "x", optional DOMString b = 1, optional long c = null,
      optional sequence<long> d = {}, optional Options e = [], optional long f = 1.5,
      optional double g = Infinity, optional Mode h = "c", optional Mode i = "a",
      optional octet j = 256, optional any k = undefined, optional long? l = null);
};

enum Mode { "a", "b" };
