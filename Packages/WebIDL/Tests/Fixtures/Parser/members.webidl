interface Members {
  constructor();
  constructor(long a, optional DOMString b = "x");
  const boolean T = true;
  const boolean F = false;
  const long HEX = 0x1F;
  const long NEGATIVE = -7;
  const long OCTAL = 017;
  const double D = 1.5e3;
  const unrestricted double I = Infinity;
  const unrestricted double M = -Infinity;
  const unrestricted float N = NaN;
  const MyLong ALIAS = 1;
  attribute DOMString plain;
  readonly attribute DOMString readOnly;
  static attribute long staticCount;
  static readonly attribute long staticReadOnly;
  stringifier attribute DOMString href;
  stringifier readonly attribute DOMString name;
  inherit attribute DOMString inherited;
  attribute DOMString required;
  stringifier;
  undefined regular();
  static Members create();
  getter DOMString (unsigned long index);
  getter any namedItem(DOMString name);
  setter undefined (DOMString name, any value);
  deleter undefined (DOMString name);
  boolean includes(any value);
  undefined variadic(long first, long... rest);
  undefined keywords(long attribute, long callback, long required, long unrestricted);
  undefined defaults(optional long a = 1, optional double b = -1.5, optional DOMString? c = null,
      optional sequence<long> d = [], optional Options e = {}, optional any f = undefined,
      optional boolean g = false, optional unrestricted double h = NaN);
  undefined annotated([Clamp] long a, optional [EnforceRange] long b);
};

interface Pairs {
  iterable<DOMString, long>;
};

interface Values {
  iterable<long>;
  async_iterable<long>;
};

interface AsyncPairs {
  async_iterable<DOMString, long>(optional Options options = {});
};

interface AsyncEmpty {
  async_iterable<long>();
};

interface Maps {
  maplike<DOMString, long>;
};

interface ReadOnlyMaps {
  readonly maplike<DOMString, long>;
};

interface Sets {
  setlike<long>;
};

interface ReadOnlySets {
  readonly setlike<long>;
};
