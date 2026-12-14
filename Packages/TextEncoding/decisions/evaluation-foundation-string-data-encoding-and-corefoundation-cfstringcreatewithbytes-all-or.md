# Evaluation, Foundation `String(data:encoding:)` and CoreFoundation `CFStringCreateWithBytes`: all-or-nothing

Any malformed input returns `nil` instead of U+FFFD, there is no streaming, and unmapped bytes fail the whole string (windows-1252 0x81 returns `nil`; the standard maps it to U+0081).
Tables differ too: KOI8-U differs in 2 code points, `kCFStringEncodingShiftJIS` maps 0x5C 0x7E to U+00A5 U+203E, Big5-HKSCS 0x87 0x40 and EUC-JP 0x8F 0xA2 0xAF fail, ISO-2022-JP passes 0x0E through, UTF-16 drops a trailing odd byte silently.
