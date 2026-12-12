var point = { x: 1 };
var y = 2;
with (point) {
  x += y;
  var read = function () { return x; };
}
