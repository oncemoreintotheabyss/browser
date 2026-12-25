const picture = document.getElementById("picture");
console.log(document.baseURI, picture.baseURI);
console.log(picture.src, new Request("data.json").url);
const bases = Array.from(document.getElementsByTagName("base"));
bases[0].setAttribute("href", "https://cdn.example/v2/");
console.log(document.baseURI, picture.src);
bases.forEach((base) => base.remove());
console.log(document.baseURI, new Request("data.json").url);
