const item = document.createElement("li");
item.textContent = "d";
const list = document.getElementById("list");
console.log(list.appendChild(item) === item, list.children.length, list.lastChild.textContent);
list.removeChild(list.firstChild);
console.log(list.children.length, list.firstElementChild.textContent);
list.insertBefore(document.createTextNode("t"), list.firstChild);
console.log(list.firstChild.nodeType, list.firstChild.data);
try {
  document.appendChild(item);
} catch (error) {
  console.log(error.name);
}
