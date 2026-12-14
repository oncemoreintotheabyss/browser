# The encoder's "restore" is a result, `bytesThenRestore`

ISO-2022-JP's handler emits an escape sequence and asks for the same scalar value again; `StreamingEncoder` appends the bytes and hands the scalar value back until the handler settles.
Rejected: the handler calling itself, which cannot return an escape and an error together (the jis0208 state escapes to ASCII before reporting an error).
