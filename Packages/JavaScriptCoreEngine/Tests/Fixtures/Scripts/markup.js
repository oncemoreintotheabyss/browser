const named = document.getElementById("named");
console.log(named.innerHTML);
console.log(named.outerHTML);
named.innerHTML = "<i>new</i>";
console.log(named.firstChild.tagName, named.textContent);
