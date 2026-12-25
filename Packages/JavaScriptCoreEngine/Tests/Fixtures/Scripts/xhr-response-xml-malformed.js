const xhr = new XMLHttpRequest();
xhr.open("GET", "malformed.xml", false);
xhr.send();
console.log(`${xhr.responseXML} ${xhr.responseText.length > 0}`);
