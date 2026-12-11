test "fib basics" {
  assert_eq(fib(0), 0)
  assert_eq(fib(1), 1)
  assert_eq(fib(2), 1)
  assert_eq(fib(3), 2)
  assert_eq(fib(10), 55)
  assert_eq(fib(20), 6765)
  assert_eq(fib(45), 1134903170)
}

test "is_prime basics" {
  assert_eq(is_prime(0), false)
  assert_eq(is_prime(1), false)
  assert_eq(is_prime(2), true)
  assert_eq(is_prime(3), true)
  assert_eq(is_prime(4), false)
  assert_eq(is_prime(17), true)
  assert_eq(is_prime(100), false)
  assert_eq(is_prime(9973), true)
}

test "reverse basics" {
  assert_eq(reverse(""), "")
  assert_eq(reverse("a"), "a")
  assert_eq(reverse("hello"), "olleh")
  assert_eq(reverse("MoonBit"), "tiBnooM")
}

test "greet format" {
  assert_eq(greet("MoonBit"), "Hello, MoonBit! MoonBit Hackathon 2026")
}
