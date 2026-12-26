const guide = document.getElementById("guide");
console.log(
  guide.target, guide.download, guide.rel, guide.relList.length, guide.relList[1],
  guide.hreflang, guide.type, guide.referrerPolicy, JSON.stringify(guide.text));

guide.relList.add("noreferrer");
guide.relList = "nofollow";
guide.ping = "https://example.org/ping \uD800";
guide.referrerPolicy = "bogus";
guide.name = "intro";
console.log(
  guide.rel, JSON.stringify(guide.getAttribute("ping")), JSON.stringify(guide.referrerPolicy),
  guide.getAttribute("name"), JSON.stringify([guide.coords, guide.charset, guide.rev, guide.shape]));

guide.text = "Write to us";
console.log(guide.textContent, guide.children.length);

const region = document.getElementById("region");
console.log(
  region.alt, region.shape, region.coords, region.noHref, JSON.stringify(region.target),
  region.relList.length);
region.noHref = false;
region.rel = "noopener";
console.log(region.hasAttribute("nohref"), region.relList.contains("noopener"));

const descriptor = Object.getOwnPropertyDescriptor(HTMLAnchorElement.prototype, "href");
console.log(descriptor.enumerable, typeof descriptor.set, "toString" in HTMLAreaElement.prototype);
