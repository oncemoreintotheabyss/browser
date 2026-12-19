// open()'s user name and password go into the request's URL; a null one leaves the URL's own.
function send(url, ...credentials) {
  const xhr = new XMLHttpRequest();
  xhr.open("GET", url, true, ...credentials);
  xhr.send();
}

send("data.txt", "user", "pass");
send("https://a:b@example.org/data.txt", null, "secret");
send("data.txt");
