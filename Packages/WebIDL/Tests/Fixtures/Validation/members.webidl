[Global=Window, Exposed=Window]
interface Window {
};

[Exposed=Window]
interface Members {
  const long LIMIT = 1;
  attribute long LIMIT;
  undefined overloaded();
  undefined overloaded(long a);
  attribute long overloaded;
  undefined arguments(long a, long a);
  undefined variadic(long... a, long b);
  static undefined prototype();
  static attribute long prototype;
  undefined ();
  const long length = 1;
  const long name = 1;
  const Dictionary text = 1;
  const octet BIG = 256;
  const double D = Infinity;
  const unrestricted double U = NaN;
  const boolean B = 1;
  const long _reserved = 1;
  undefined toString();
  stringifier attribute long count;
  stringifier;
};

[Exposed=Window]
interface Special {
  getter long (unsigned long index);
  getter long (unsigned long index);
  setter undefined (DOMString name, long value);
  deleter undefined (unsigned long index);
  getter long (long index);
  getter long (DOMString a, DOMString b);
  getter long (optional DOMString name);
};

[Exposed=Window]
interface Indexed {
  getter long item(unsigned long index);
  readonly attribute unsigned long length;
};

[Exposed=Window]
interface IndexedSetter : Indexed {
  setter undefined (unsigned long index, long value);
};

callback interface NoOperation {
  const long A = 1;
};

callback interface TwoOperations {
  undefined first();
  undefined second();
};

enum Repeats { "a", "b", "a" };

dictionary Dictionary {
};

dictionary Parent {
  long shared;
};

dictionary Child : Parent {
  long shared;
  long own;
  long own;
};
