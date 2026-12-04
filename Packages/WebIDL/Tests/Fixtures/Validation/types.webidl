[Global=Window, Exposed=Window]
interface Window {
};

dictionary Dict {
  long a;
};

enum Mode { "a", "b" };

callback Callback = undefined ();

[LegacyTreatNonObjectAsNull]
callback LegacyCallback = undefined ();

typedef long? NullableLong;

typedef any Any;

[Exposed=Window]
interface Base {
};

[Exposed=Window]
interface Derived : Base {
};

[Exposed=Window]
interface Types {
  // Valid.
  undefined valid((long or DOMString) a, (Base or Mode or sequence<long>)? b, (Callback or Dict) c);
  // Unknown identifiers.
  undefined unknown(Unknown a, sequence<AlsoUnknown> b);
  // Nullable types.
  undefined nullables(NullableLong? a, (long or DOMString?)? b, (long or Dict)? c);
  // Unions.
  undefined unions((Any or long) a, (long? or DOMString?) b, (long or double) c, (Dict or long?) d);
  undefined related((Base or Derived) a, (Base or Window) b, (LegacyCallback or Dict) c);
  undefined strings((DOMString or Mode) a, (DOMString or async_sequence<long>) b);
  // Positions.
  undefined positions(undefined a, Dict? b, (long or undefined) c);
  attribute sequence<long> sequenceAttribute;
  attribute (Dict or long) unionAttribute;
  attribute Promise<long> writablePromise;
  readonly attribute record<DOMString, long> recordAttribute;
  undefined arrays(FrozenArray<long> a, ObservableArray<long> b);
  static attribute ObservableArray<long> staticObservable;
  attribute FrozenArray<Dict> frozenDictionaries;
  attribute FrozenArray<long> frozen;
  attribute ObservableArray<long> observable;
};

dictionary Positions {
  undefined a;
  Dict? b;
};

typedef long Long;
typedef Long AnotherLong;
typedef (long or Cycle) Cycle;
