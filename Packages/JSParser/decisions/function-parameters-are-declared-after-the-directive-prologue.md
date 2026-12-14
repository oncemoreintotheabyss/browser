# Function parameters are declared after the directive prologue

A `"use strict"` in the body applies to the parameters and the name before it, so they are parsed first, then checked and declared once the prologue has been read.
A body with `"use strict"` and non-simple parameters is an error, so only plain names are ever rechecked.
