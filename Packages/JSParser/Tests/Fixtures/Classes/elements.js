class A extends B {
  #p = 1;
  static q;
  'r' = this.#p
  constructor() { super(); super.m }
  get #s() { return #p in this }
  set #s(v) {}
  static async *[k]() {}
  static { this.q = 1 }
}
(class {})
