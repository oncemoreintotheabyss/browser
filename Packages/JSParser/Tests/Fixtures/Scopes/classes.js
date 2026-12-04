class A extends B {
  #a = this;
  static b = () => this.#a;
  constructor() { super(); A; }
  get #c() { return super.d; }
  set #c(e) {}
  static { var f = #a in A; }
}
var g = class C { m() { return C; } };
