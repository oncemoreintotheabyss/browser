{ function a() {} }
if (b) function c() {}
let d;
{ function d() {} }
function e(f) { { function f() {} } { let g; { function g() {} } } }
try {} catch (h) { { function h() {} } }
{ function i() {} function i() {} }
{ async function j() {} }
