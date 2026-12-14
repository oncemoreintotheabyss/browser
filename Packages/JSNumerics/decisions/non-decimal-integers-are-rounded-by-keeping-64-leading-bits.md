# Non-decimal integers are rounded by keeping 64 leading bits and a sticky bit

One pass, no big integers, and correct for any number of digits, where accumulating into a `Double` digit by digit rounds more than once.
It is checked against Swift's hexadecimal float parser on random digit strings.
