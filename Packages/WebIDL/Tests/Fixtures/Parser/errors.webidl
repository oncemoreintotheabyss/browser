interface Good {
  attribute long one;
};

interface Bad {
  attribute long;
};

interface AlsoGood {
};

enum Empty { };

dictionary Missing {
  long a
};

interface Last {
  attribute long last;
};
