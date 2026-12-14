# Malformed lists are drawn, not rejected

One stack serves clips, transforms, and opacity groups, as the DisplayList contract allows.
Any pop closes the innermost push.
Nothing traps, and nothing is thrown for an unbalanced list: a browser should draw what it can.
