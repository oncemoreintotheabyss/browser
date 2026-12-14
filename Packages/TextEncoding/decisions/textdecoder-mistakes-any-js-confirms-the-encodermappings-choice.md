# `textdecoder-mistakes.any.js` confirms the `encoderMappings` choice

Its "WPT mislabels" tests say the `data-cp` of U+00A5, U+203E, and U+2212 in the Japanese character files does not match what the bytes decode to, which is exactly what the manifests' `encoderMappings` encode.
