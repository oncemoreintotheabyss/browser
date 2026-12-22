class Base {}
class Derived extends Base {
  field = eval("1");
  constructor() { super(); eval("2"); }
  method() { return () => eval("3"); }
  static { eval("4"); }
}
