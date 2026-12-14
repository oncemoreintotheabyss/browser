# Multi-byte index tables are generated in parts of 3850 code points, one array per file

, joined when the index is first used.
A single array literal for index gb18030 is about 2400 lines, far over SwiftLint's file length limit, and the lint config is shared.
Rejected: disabling `file_length` in generated files or excluding `Generated/` from the package's `script/lint` (both weaken a check), and packing the table into a string literal (compact, but unreadable in review and a trick).
