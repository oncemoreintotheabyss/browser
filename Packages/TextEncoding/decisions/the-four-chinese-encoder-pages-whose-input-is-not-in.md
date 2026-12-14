# The four Chinese encoder pages whose input is not in the subtest names were ported by evaluating them

A throwaway Ruby script took each page's inline script (with `resources/ranges.js` for gb18030), replaced its `encode` with one that records its arguments, ran it with macOS's JavaScript for Automation, and wrote the fixture; the case counts match WPTSubtests'.
Rejected: transcribing gb18030's 207 range cases by hand.
