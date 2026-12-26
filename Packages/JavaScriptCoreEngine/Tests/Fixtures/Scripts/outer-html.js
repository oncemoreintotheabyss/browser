const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};

document.body.innerHTML = `<div id="parent"><p id="target">old</p></div>`;
const parent = document.getElementById("parent");
document.getElementById("target").outerHTML = "<i>1</i>text<b>2</b>";
console.log(parent.innerHTML);

const table = document.createElement("table");
table.innerHTML = "<tr><td>a</td></tr>";
table.querySelector("td").outerHTML = "<td>b</td><td>c</td>";
console.log(table.innerHTML);

const lone = document.createElement("div");
lone.outerHTML = "<i>x</i>";
console.log(lone.outerHTML);

const fragment = document.createDocumentFragment();
fragment.appendChild(document.createElement("p"));
fragment.firstChild.outerHTML = "<tr><td>x</td></tr><i>y</i>";
const holder = document.createElement("div");
holder.appendChild(fragment);
console.log(holder.innerHTML);

parent.firstChild.outerHTML = null;
console.log(parent.innerHTML);

console.log(errorName(() => { document.documentElement.outerHTML = "<p>x</p>"; }));
