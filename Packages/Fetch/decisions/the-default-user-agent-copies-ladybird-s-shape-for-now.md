# The default `User-Agent` copies Ladybird's shape for now

`Mozilla/5.0 (<frozen platform>) Abyss/0.1 AppleWebKit/537.36 (KHTML, like Gecko) Chrome/<version> Safari/537.36`.
The platform token is what Safari and Chrome send (`Intel Mac OS X 10_15_7` on every Mac, `iPhone; CPU iPhone OS …` on iOS), because servers serve broken pages to tokens they don't recognize.
Rejected: the earlier `Apple Silicon Mac OS X`, which no browser sends.
"Abyss" is a working code name.
The longer-term design (an honest default, masquerading only when needed, automated version bumps, "macOS" vs "Mac OS X") is issue 1315.
