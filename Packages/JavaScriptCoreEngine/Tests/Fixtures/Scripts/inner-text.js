const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};

const division = document.body.appendChild(document.createElement("div"));
division.innerHTML = "<b>bold</b> text";
console.log(division.innerText, division.outerText);

division.innerText = "one\ntwo\r\nthree\rfour";
console.log(division.innerHTML);

division.innerText = null;
console.log(division.childNodes.length);

division.innerHTML = "a<span>b</span>c";
division.childNodes[1].outerText = "x\ny";
console.log(division.innerHTML, division.childNodes.length);

division.innerHTML = "a<span>b</span>";
division.lastChild.outerText = "";
console.log(division.innerHTML, division.childNodes.length);

console.log(errorName(() => { document.createElement("p").outerText = "z"; }));
