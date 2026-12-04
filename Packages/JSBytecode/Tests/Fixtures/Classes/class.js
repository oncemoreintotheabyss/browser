class Point extends Object {
  x = 1;
  static origin = new Point();
  constructor() {
    super();
  }
  get length() {
    return super.valueOf() === this;
  }
}
