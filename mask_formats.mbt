// Format validators for sensitive fields.
//
// A masking function alone cannot tell whether a cell really holds the value
// its column claims to hold. These predicates answer that question, so callers
// can refuse to "successfully mask" a value that was never sensitive to begin
// with (for example a placeholder such as "n/a" or a test fixture).

///|
/// True when `c` is an ASCII digit.
fn is_ascii_digit(c : Char) -> Bool {
  c >= '0' && c <= '9'
}

///|
/// True when `c` is an ASCII letter.
fn is_ascii_alpha(c : Char) -> Bool {
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
}

///|
/// True when `c` falls in the common CJK unified ideograph block.
fn is_cjk_ideograph(c : Char) -> Bool {
  c >= '一' && c <= '龥'
}

///|
/// Numeric value of a decimal digit character, or -1 when `c` is not a digit.
fn digit_value(c : Char) -> Int32 {
  let digits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']
  for i in 0..<10 {
    if digits[i] == c {
      return i
    }
  }
  -1
}

///|
/// True when `s` is non-empty and made only of ASCII digits.
pub fn is_digits(s : String) -> Bool {
  if s.length() == 0 {
    return false
  }
  for c in s.to_array() {
    if !is_ascii_digit(c) {
      return false
    }
  }
  true
}

///|
/// True when `s` looks like a mainland China mobile number: 11 digits
/// starting with 13 through 19.
pub fn is_cn_mobile(s : String) -> Bool {
  let t = text_trim(s)
  if t.char_length() != 11 || !is_digits(t) {
    return false
  }
  let chars = t.to_array()
  chars[0] == '1' && chars[1] >= '3' && chars[1] <= '9'
}

///|
/// True when `s` looks like an 18-character mainland ID card: 17 digits
/// followed by a digit or the check letter X.
pub fn is_cn_id_card(s : String) -> Bool {
  let t = text_trim(s)
  if t.char_length() != 18 {
    return false
  }
  let chars = t.to_array()
  for i in 0..<17 {
    if !is_ascii_digit(chars[i]) {
      return false
    }
  }
  let last = chars[17]
  is_ascii_digit(last) || last == 'X' || last == 'x'
}

///|
/// True when `s` has exactly one `@` with a non-empty local part and a domain
/// that contains an interior dot.
pub fn is_email(s : String) -> Bool {
  let t = text_trim(s)
  let chars = t.to_array()
  let n = chars.length()
  let mut at = -1
  for i in 0..<n {
    if chars[i] == '@' {
      if at >= 0 {
        return false
      }
      at = i
    }
  }
  if at <= 0 || at >= n - 1 {
    return false
  }
  let mut has_dot = false
  for i in (at + 1)..<n {
    if chars[i] == '.' && i > at + 1 && i < n - 1 {
      has_dot = true
    }
  }
  has_dot
}

///|
/// True when `s` is 16 to 19 digits, the usual shape of a bank card number.
pub fn is_bank_card(s : String) -> Bool {
  let t = text_trim(s)
  let n = t.char_length()
  n >= 16 && n <= 19 && is_digits(t)
}

///|
/// True when `s` looks like a mainland IPv4 address with every octet in 0..255.
pub fn is_ipv4(s : String) -> Bool {
  let parts = text_split(text_trim(s), '.')
  if parts.length() != 4 {
    return false
  }
  for part in parts {
    if !is_digits(part) || part.length() > 3 {
      return false
    }
    let mut octet = 0
    for c in part.to_array() {
      octet = octet * 10 + digit_value(c)
    }
    if octet > 255 {
      return false
    }
  }
  true
}

///|
/// True when `s` looks like a mainland license plate: one CJK province
/// character, one letter, then five or six alphanumerics.
pub fn is_cn_license_plate(s : String) -> Bool {
  let t = text_trim(s)
  let chars = t.to_array()
  let n = chars.length()
  if n != 7 && n != 8 {
    return false
  }
  if !is_cjk_ideograph(chars[0]) || !is_ascii_alpha(chars[1]) {
    return false
  }
  for i in 2..<n {
    let c = chars[i]
    if !is_ascii_digit(c) && !is_ascii_alpha(c) {
      return false
    }
  }
  true
}

///|
/// True when `s` looks like a passport number: one or two leading letters
/// followed by six to eight digits.
pub fn is_passport(s : String) -> Bool {
  let t = text_trim(s)
  let chars = t.to_array()
  let n = chars.length()
  if n < 7 || n > 10 {
    return false
  }
  let mut i = 0
  while i < n && is_ascii_alpha(chars[i]) {
    i = i + 1
  }
  if i == 0 || i > 2 {
    return false
  }
  while i < n {
    if !is_ascii_digit(chars[i]) {
      return false
    }
    i = i + 1
  }
  true
}

///|
/// True when an 18-character ID card also passes the GB 11643-1999 check code:
/// the final character must equal the weighted sum of the first 17 digits.
///
/// `is_cn_id_card` only checks the shape, so a typo in one digit still passes
/// it. This predicate rejects such typos.
pub fn is_cn_id_card_checksum(s : String) -> Bool {
  let t = text_trim(s)
  if !is_cn_id_card(t) {
    return false
  }
  let chars = t.to_array()
  let weights = [7, 9, 10, 5, 8, 4, 2, 1, 6, 3, 7, 9, 10, 5, 8, 4, 2]
  let mut sum = 0
  for i in 0..<17 {
    sum = sum + digit_value(chars[i]) * weights[i]
  }
  let codes = ['1', '0', 'X', '9', '8', '7', '6', '5', '4', '3', '2']
  let expected = codes[sum % 11]
  let last = chars[17]
  if expected == 'X' {
    last == 'X' || last == 'x'
  } else {
    last == expected
  }
}

///|
/// True when a bank card number also passes the Luhn check.
///
/// `is_bank_card` only checks the digit count, so a mistyped digit still
/// passes it. This predicate rejects such typos.
pub fn is_bank_card_luhn(s : String) -> Bool {
  let t = text_trim(s)
  if !is_bank_card(t) {
    return false
  }
  let chars = t.to_array()
  let mut sum = 0
  let mut double = false
  let mut i = chars.length()
  while i > 0 {
    i = i - 1
    let mut d = digit_value(chars[i])
    if double {
      d = d * 2
      if d > 9 {
        d = d - 9
      }
    }
    sum = sum + d
    double = !double
  }
  sum % 10 == 0
}

///|
/// True when the first two digits of `s` are a GB/T 2260 province-level code.
///
/// Shape checks (`is_cn_id_card`) and the GB 11643-1999 check digit
/// (`is_cn_id_card_checksum`) both pass for numbers whose region does not
/// exist. This predicate rejects those fabricated numbers.
pub fn is_cn_id_card_region(s : String) -> Bool {
  let t = text_trim(s)
  if !is_cn_id_card(t) {
    return false
  }
  let chars = t.to_array()
  let code = digit_value(chars[0]) * 10 + digit_value(chars[1])
  match code {
    11 | 12 | 13 | 14 | 15 => true // Jing-Jin-Ji-Jin-NeiMenggu
    21 | 22 | 23 => true // Liao-Ji-Hei
    31 | 32 | 33 | 34 | 35 | 36 | 37 => true // Hu-Su-Zhe-Wan-Min-Gan-Lu
    41 | 42 | 43 | 44 | 45 | 46 => true // Yu-E-Xiang-Yue-Gui-Qiong
    50 | 51 | 52 | 53 | 54 => true // YuChuan-Chuan-Gui-Qian-Dian-Zang
    61 | 62 | 63 | 64 | 65 => true // Shan-Gan-Qing-Ning-Xin
    71 | 81 | 82 => true // Taiwan, Hong Kong, Macau
    _ => false
  }
}

///|
/// True when `s` passes shape, checksum and region checks together.
pub fn is_cn_id_card_strong(s : String) -> Bool {
  is_cn_id_card_checksum(s) && is_cn_id_card_region(s)
}
