var counter = 1;
{
  let local = 2;
  eval("");
}
// eval code:
delete local;
delete counter;
typeof local;
local += 1;
