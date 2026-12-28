const later = document.getElementById("later");
later.setAttribute("onclick", "console.log('clicked', this.id)");
console.log(typeof later.onclick, later.onclick.name);
later.dispatchEvent(new Event("click"));

later.onclick = () => console.log("property");
later.dispatchEvent(new Event("click"));

later.setAttribute("onclick", "console.log('attribute again')");
later.dispatchEvent(new Event("click"));

later.removeAttribute("onclick");
console.log(later.onclick);
later.dispatchEvent(new Event("click"));
