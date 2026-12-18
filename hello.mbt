// MoonBit Hackathon 2026 - auto-submission demo library

///|
/// fibonacci, iterative
pub fn fib(n : Int32) -> Int32 {
  if n <= 1 {
    return n
  }
  let mut a = 0
  let mut b = 1
  for _ in 2..<=n {
    let c = a + b
    a = b
    b = c
  }
  b
}

///|
/// trial-division primality test
pub fn is_prime(n : Int32) -> Bool {
  if n < 2 {
    return false
  }
  if n % 2 == 0 {
    return n == 2
  }
  let mut d = 3
  while d * d <= n {
    if n % d == 0 {
      return false
    }
    d += 2
  }
  true
}

///|
/// reverse a string
pub fn reverse(s : String) -> String {
  let chars = s.to_array()
  let len = chars.length()
  let res = Array::make(len, '\u{0000}')
  for i in 0..<len {
    res[len - 1 - i] = chars[i]
  }
  String::from_array(res)
}

///|
/// entrypoint for JS/WASM hosts
pub fn greet(name : String) -> String {
  "Hello, " + name + "! MoonBit Hackathon 2026"
}
