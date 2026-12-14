# Logical properties are their own longhands until the element's writing mode is known

`margin-inline-start` and its kind are `PropertyID.logical`, mapped onto physical longhands once `writing-mode` and `direction` are computed for the element, as CSS Logical Properties 1, section 4, requires (they cascade with the physical ones in the same logical property group).
