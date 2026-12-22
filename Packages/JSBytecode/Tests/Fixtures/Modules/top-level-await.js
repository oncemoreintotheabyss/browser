var counter = 1;
let captured = await counter;
function read() {
  return captured + this;
}
read();
