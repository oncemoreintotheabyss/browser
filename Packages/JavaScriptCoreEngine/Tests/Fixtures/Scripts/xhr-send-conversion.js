// send() converts its argument before its own steps run, so a toString that sends first
// leaves the outer send() to find the request already sent.
const request = new XMLHttpRequest();
request.open("POST", "data.txt");
try {
  request.send({ toString() { request.send("inner"); return "outer"; } });
} catch (error) {
  console.log(error.name);
}
