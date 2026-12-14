# Sniffing lives here, not in Fetch

It is the MIME Sniffing Standard, it works on bytes and a supplied type alone, and the loader and Images both need it without needing Fetch.
Fetch itself never sniffs a response's type; HTML does, after fetching.
