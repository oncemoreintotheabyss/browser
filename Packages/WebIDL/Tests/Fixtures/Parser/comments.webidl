// A line comment before everything.
/* A block
   comment. */
interface /* inline */ Commented // trailing
{
  /**
   * A documentation comment.
   */
  attribute long value; // after a member
  /* between */ undefined method(/* in arguments */ long a /* after */);
};
// At the end.
