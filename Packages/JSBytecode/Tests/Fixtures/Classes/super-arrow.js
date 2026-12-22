class Base {}
class Derived extends Base {
  constructor() {
    const bind = () => super();
    const read = () => () => this;
    const ignore = () => 1;
    bind();
    return read()();
  }
}
