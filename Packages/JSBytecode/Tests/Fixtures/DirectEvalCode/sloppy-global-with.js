let outer = 1;
{
  let inner = 2;
  with ({}) eval("");
}
// eval code:
var declared = outer + inner;
let own = inner;
