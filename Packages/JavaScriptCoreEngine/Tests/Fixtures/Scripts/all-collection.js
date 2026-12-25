const all = document.all;
console.log(Object.getPrototypeOf(all) === HTMLAllCollection.prototype, Object.prototype.toString.call(all), all.length);
console.log(all[0].localName, all.item(0).localName, all.item("1").localName, all.item() === null, all[99]);
console.log(all.first.id, all.namedItem("first").id, all.picture.localName, all.namedItem("ignored"), all.ignored);
const twins = all.namedItem("twin");
console.log(twins instanceof HTMLCollection, twins.length, all.item("twin").length, all.twin.length);
console.log(document.all === all, "0" in all, "first" in all, "missing" in all, Object.keys(all).length);
document.body.append(document.createElement("span"));
console.log(all.length, all[all.length - 1].localName, typeof all.length);
try { new HTMLAllCollection(); } catch (error) { console.log(error.name); }
console.log(new DOMParser().parseFromString("<p>", "text/html").all.length);
