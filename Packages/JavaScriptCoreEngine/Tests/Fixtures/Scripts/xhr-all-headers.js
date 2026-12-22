const request = new XMLHttpRequest();
request.open("GET", "headers.asis", false);
request.send();
console.log(JSON.stringify(request.getAllResponseHeaders()));
