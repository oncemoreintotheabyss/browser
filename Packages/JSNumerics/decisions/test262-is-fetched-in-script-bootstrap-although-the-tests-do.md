# test262 is fetched in `script/bootstrap` although the tests do not read it

It costs CI a sparse fetch of a few folders, and it keeps the pinned commit in one executable place next to the fixtures that cite it.
