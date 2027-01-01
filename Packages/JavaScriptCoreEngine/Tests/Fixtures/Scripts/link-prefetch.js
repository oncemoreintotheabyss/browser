const link = document.createElement("link");
link.rel = "prefetch";
link.href = "next.html";
link.as = "document";
link.referrerPolicy = "no-referrer";
link.onload = () => console.log("prefetch load");
link.onerror = () => console.log("prefetch error");
document.head.appendChild(link);

link.href = "later.html";
link.crossOrigin = "anonymous";

const sheet = document.createElement("link");
sheet.rel = "stylesheet";
sheet.href = "sheet.css";
document.head.appendChild(sheet);

console.log(link.relList.supports("prefetch"));
