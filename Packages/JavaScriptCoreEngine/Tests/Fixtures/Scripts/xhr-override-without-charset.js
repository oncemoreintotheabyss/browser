// An override MIME type without a charset leaves the response's charset to decode the text.
const request = new XMLHttpRequest();
request.open("GET", "data.txt", false);
request.overrideMimeType("text/xml");
request.send();
console.log(JSON.stringify(request.responseText));
