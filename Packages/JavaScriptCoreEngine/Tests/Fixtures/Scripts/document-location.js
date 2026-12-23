const parsed = new DOMParser().parseFromString("<p>", "text/html");
console.log(document.location === location, document.location.href, parsed.location);
console.log(JSON.stringify(document.referrer), JSON.stringify(parsed.referrer));
