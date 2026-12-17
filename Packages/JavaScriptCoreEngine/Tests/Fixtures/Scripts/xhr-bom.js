// A byte order mark decides the encoding of responseText, whatever the charset says.
const request = new XMLHttpRequest();
request.open("GET", "data.txt", false);
request.send();
console.log(JSON.stringify(request.responseText));
