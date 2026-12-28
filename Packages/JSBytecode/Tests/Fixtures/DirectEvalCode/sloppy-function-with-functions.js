(function () {
  function f() {}
  function g() {}
  with ({}) eval("");
});
// eval code:
function f() {}
{ function g() {} }
f = g;
