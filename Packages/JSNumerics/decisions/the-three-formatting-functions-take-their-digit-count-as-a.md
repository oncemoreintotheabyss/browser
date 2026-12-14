# The three formatting functions take their digit count as a `Double` and return `nil` for a RangeError

The count is the argument after ToNumber (`nil` for `undefined` where that differs from 0); truncation, the range check, and the order of that check relative to the NaN and infinity cases all happen here, because the three methods order them differently and that order is observable.
