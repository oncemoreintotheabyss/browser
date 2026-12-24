const text = document.createTextNode("Hello world");
console.log(`${text.substringData(6, 5)} ${text.substringData(6, 100)}`);
text.insertData(5, ",");
text.deleteData(0, 1);
text.replaceData(0, 4, "Jello");
console.log(text.data);
try {
  text.substringData(100, 1);
} catch (error) {
  console.log(error.name);
}

const holder = document.getElementById("holder");
holder.appendChild(text);
const rest = text.splitText(5);
console.log([
  JSON.stringify(text.data), JSON.stringify(rest.data), text.nextSibling === rest,
  rest.parentNode === holder,
].join(" "));

const marker = document.createElement("i");
console.log(holder.insertAdjacentElement("afterbegin", marker) === marker);
holder.insertAdjacentText("beforeend", "!");
console.log(`${holder.firstChild === marker} ${holder.lastChild.data}`);
console.log(document.createElement("b").insertAdjacentElement("beforebegin", marker));
try {
  holder.insertAdjacentText("sideways", "x");
} catch (error) {
  console.log(error.name);
}
