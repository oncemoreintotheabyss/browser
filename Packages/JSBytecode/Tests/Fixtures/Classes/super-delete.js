class Derived extends Object {
  constructor() {
    delete super[(super(), "key")];
  }

  method() {
    delete super.name;
  }
}
