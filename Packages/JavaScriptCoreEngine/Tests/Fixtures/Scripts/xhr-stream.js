// The clock stands still until a test moves it.
let time = 1000;
Date.now = () => time;
const xhr = new XMLHttpRequest();
xhr.onreadystatechange = () => console.log("state", xhr.readyState, xhr.responseText);
for (const type of ["progress", "load", "error", "abort", "timeout", "loadend"]) {
  xhr.addEventListener(type, (event) => console.log(type, event.loaded, event.total));
}
xhr.open("GET", "data.txt");
xhr.send();
