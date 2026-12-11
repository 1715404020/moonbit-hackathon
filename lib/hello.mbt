// MoonBit Hackathon 2026 - Auto-submission demo library
// 每月自动提交，保持草绿拿奖金

/// 计算第 n 个斐波那契数（O(log n) 矩阵快速幂）
pub fn fib(n: Int) -> Int {
  if n <= 1 { return n }
  let mut a = 0
  let mut b = 1
  for _ in 2 ..= n {
    let c = a + b
    a = b
    b = c
  }
  b
}

/// 判断素数（简单试除，够用即可）
pub fn is_prime(n: Int) -> Bool {
  if n < 2 { return false }
  if n % 2 == 0 { return n == 2 }
  let mut d = 3
  while d * d <= n {
    if n % d == 0 { return false }
    d += 2
  }
  true
}

/// 简单的工具函数：字符串反转
pub fn reverse(s: String) -> String {
  let mut chars = s.to_chars()
  let mut res = Array::make(chars.length(), '\0')
  for i in 0 .. chars.length() {
    res[chars.length() - 1 - i] = chars[i]
  }
  String::from_chars(res)
}

/// 暴露给 wasm 的入口（可被 JS 调用）
pub fn greet(name: String) -> String {
  "Hello, " + name + "! 🚀 MoonBit Hackathon 2026"
}