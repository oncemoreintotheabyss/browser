let outer = 1;
{
  let inner = 2;
  with ({}) eval("outer + inner");
}
