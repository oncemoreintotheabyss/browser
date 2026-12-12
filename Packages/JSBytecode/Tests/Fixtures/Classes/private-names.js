class Counter {
  #count = 0;
  static #made = 0;
  get #double() { return this.#count * 2; }
  #bump() { this.#count++; }
  next() { this.#bump(); return this.#double; }
  static has(object) { return #count in object; }
}
