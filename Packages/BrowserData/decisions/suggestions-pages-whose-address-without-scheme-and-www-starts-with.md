# Suggestions: pages whose address, without scheme and `www.`, starts with the text come first (an indexed range query on `address_key`), then pages whose URL or title contains it; each group by visit count, then last visit

Text of three or more characters is found through an FTS5 trigram index (external content, kept in step by triggers), which finds substrings without reading every row; shorter text is matched with `LIKE` over `pages`.
Typed text is matched literally: it becomes a quoted FTS5 phrase, or an escaped `LIKE` pattern.
Measured on this machine (release build) with 300,000 visits to 100,000 pages: a suggestion query took 11 to 14 ms for text matching tens of thousands of pages and under 1 ms for selective text; visit search took 50 to 180 ms for the broadest text (fine for a history window behind a short debounce); most visited under 1 ms.
