class Derived extends Object {
  constructor(key) {
    super();
    super[key] += 1;
  }
  method(object, key) {
    object[key] *= 2;
    super[key] = 3;
    return super.name;
  }
}
