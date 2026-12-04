[Global=(Window,Main), Exposed=Window]
interface Window {
};

[Exposed=(Window,Worker), Clamp, LegacyNoInterfaceObject=1, NamedConstructor=Image(), Unknown]
interface Attributes {
  [Clamp] attribute long misplacedClamp;
  attribute [Clamp] long clamped;
  readonly attribute [EnforceRange] long readOnlyEnforced;
  attribute [Clamp] DOMString clampedString;
  attribute [Clamp, EnforceRange] long both;
  attribute [LegacyNullToEmptyString] DOMString empty;
  attribute [LegacyNullToEmptyString] long notString;
  undefined passThrough([Clamp] long a, optional [EnforceRange] long b, [Clamp] optional long c);
  undefined buffers([AllowShared] ArrayBuffer a, [AllowShared] Uint8Array b, [AllowResizable] long c);
  [SameObject] attribute Window writableSame;
  [SameObject] readonly attribute DOMString stringSame;
  [Replaceable, PutForwards=name] readonly attribute Window both2;
  [PutForwards=missing] readonly attribute Window forwards;
  [NewObject] DOMString created();
  [NewObject] Window window();
  [Unscopable] static undefined staticUnscopable();
  [CEReactions, Reflect] attribute DOMString reflected;
  [Exposed=*] undefined everywhere();
};

[Exposed=Window]
interface Window2 : Window {
};

[Global=Worker, Exposed=Worker]
interface WorkerGlobal {
  constructor();
  getter long (unsigned long index);
};

[Exposed=Window]
namespace Space {
  [Replaceable] readonly attribute long value;
};

interface Unexposed {
};

namespace AlsoUnexposed {
};

[Exposed=Window]
interface Iterables {
  iterable<long>;
  setlike<long>;
  attribute long values;
};

[Exposed=Window]
interface Pairs {
  getter long (unsigned long index);
  iterable<long, long>;
};

[Exposed=Window]
interface AsyncIterables {
  async_iterable<long>(long required);
};
