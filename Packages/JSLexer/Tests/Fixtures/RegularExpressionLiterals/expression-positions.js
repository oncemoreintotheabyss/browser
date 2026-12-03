a = /b/g;
a(/b/, /c/);
[/a/, /b/];
a ? /b/ : /c/;
a || /b/;
!/a/;
typeof /a/;
return /a/;
({ a: /b/ });
a => /b/;
{ /a/ }
; /a/
if (a) /b/;
while (a) /b/.test(c);
function a(b = {}) {} /c/;
class A { b() {} } /c/;
