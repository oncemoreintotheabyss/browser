dictionary Base {
  long base;
};

[Exposed=Window]
dictionary Options : Base {
  required DOMString name;
  required [EnforceRange] long count;
  boolean flag = false;
  DOMString text = "default";
  sequence<long> list = [];
  Base nested = {};
  any value = null;
  [Clamp] long clamped;
};

partial dictionary Options {
  long more;
};

enum Mode { "a", "b-c", "" };

enum Trailing { "x", "y", };

typedef (long or DOMString) LongOrString;

typedef [Clamp] long ClampedLong;

callback Handler = undefined (Event event, optional long detail);

[LegacyTreatNonObjectAsNull]
callback EventHandlerNonNull = any (Event event);
