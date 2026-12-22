class C {
  #x = 1;
  m() {
    return eval("");
  }
}
// eval code:
this.#x;
#x in this;
(class {
  read(object) {
    return object.#x;
  }
});
