// MoonBit Hackathon 2026 - 自动化测试用例
// 每次 push 会自动跑这些测试

fn test_fib() {
  // 基础值
  @test.assert_eq(fib(0), 0)
  @test.assert_eq(fib(1), 1)
  @test.assert_eq(fib(2), 1)
  @test.assert_eq(fib(3), 2)
  @test.assert_eq(fib(10), 55)
  @test.assert_eq(fib(20), 6765)
  // 大数值测试（防溢出）
  @test.assert_eq(fib(45), 1134903170)
}

fn test_is_prime() {
  @test.assert_eq(is_prime(0), false)
  @test.assert_eq(is_prime(1), false)
  @test.assert_eq(is_prime(2), true)
  @test.assert_eq(is_prime(3), true)
  @test.assert_eq(is_prime(4), false)
  @test.assert_eq(is_prime(17), true)
  @test.assert_eq(is_prime(100), false)
  @test.assert_eq(is_prime(9973), true) // 较大素数
}

fn test_reverse() {
  @test.assert_eq(reverse(""), "")
  @test.assert_eq(reverse("a"), "a")
  @test.assert_eq(reverse("hello"), "olleh")
  @test.assert_eq(reverse("MoonBit"), "tiBnooM")
  @test.assert_eq(reverse("中文测试"), "试测文中")
}

fn test_greet() {
  @test.assert_eq(greet("MoonBit"), "Hello, MoonBit! 🚀 MoonBit Hackathon 2026")
  @test.assert_eq(greet(""), "Hello, ! 🚀 MoonBit Hackathon 2026")
}