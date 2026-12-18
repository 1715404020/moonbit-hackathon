///|
test "fib basics" {
  assert_eq(@moonbit-hackathon.fib(0), 0)
  assert_eq(@moonbit-hackathon.fib(1), 1)
  assert_eq(@moonbit-hackathon.fib(2), 1)
  assert_eq(@moonbit-hackathon.fib(3), 2)
  assert_eq(@moonbit-hackathon.fib(10), 55)
  assert_eq(@moonbit-hackathon.fib(20), 6765)
  assert_eq(@moonbit-hackathon.fib(45), 1134903170)
  // edge: large n still terminates
  assert_eq(@moonbit-hackathon.fib(46), 1836311903)
}

///|
test "is_prime basics" {
  assert_eq(@moonbit-hackathon.is_prime(0), false)
  assert_eq(@moonbit-hackathon.is_prime(1), false)
  assert_eq(@moonbit-hackathon.is_prime(2), true)
  assert_eq(@moonbit-hackathon.is_prime(3), true)
  assert_eq(@moonbit-hackathon.is_prime(4), false)
  assert_eq(@moonbit-hackathon.is_prime(17), true)
  assert_eq(@moonbit-hackathon.is_prime(100), false)
  assert_eq(@moonbit-hackathon.is_prime(9973), true)
  // edge: negative numbers
  assert_eq(@moonbit-hackathon.is_prime(-1), false)
  assert_eq(@moonbit-hackathon.is_prime(-7), false)
}

///|
test "reverse basics" {
  assert_eq(@moonbit-hackathon.reverse(""), "")
  assert_eq(@moonbit-hackathon.reverse("a"), "a")
  assert_eq(@moonbit-hackathon.reverse("hello"), "olleh")
  assert_eq(@moonbit-hackathon.reverse("MoonBit"), "tiBnooM")
  // edge: unicode
  assert_eq(@moonbit-hackathon.reverse("中文"), "文中")
}

///|
test "greet format" {
  assert_eq(
    @moonbit-hackathon.greet("MoonBit"),
    "Hello, MoonBit! MoonBit Hackathon 2026",
  )
  assert_eq(@moonbit-hackathon.greet(""), "Hello, ! MoonBit Hackathon 2026")
}
