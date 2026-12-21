// Text normalization and splitting helpers.

///|
fn is_space_char(c : Char) -> Bool {
  c == ' ' || c == '\t' || c == '\r' || c == '\n'
}

///|
/// Unicode White_Space property, kept separate from ASCII text normalization.
fn is_unicode_whitespace_char(c : Char) -> Bool {
  c == '\t' ||
  c == '\n' ||
  c == '\u{000B}' ||
  c == '\u{000C}' ||
  c == '\r' ||
  c == ' ' ||
  c == '\u{0085}' ||
  c == '\u{00A0}' ||
  c == '\u{1680}' ||
  c == '\u{2000}' ||
  c == '\u{2001}' ||
  c == '\u{2002}' ||
  c == '\u{2003}' ||
  c == '\u{2004}' ||
  c == '\u{2005}' ||
  c == '\u{2006}' ||
  c == '\u{2007}' ||
  c == '\u{2008}' ||
  c == '\u{2009}' ||
  c == '\u{200A}' ||
  c == '\u{2028}' ||
  c == '\u{2029}' ||
  c == '\u{202F}' ||
  c == '\u{205F}' ||
  c == '\u{3000}'
}

///|
/// Trim ASCII whitespace from both ends.
pub fn text_trim(s : String) -> String {
  let chars = s.to_array()
  let n = chars.length()
  let mut start = 0
  while start < n && is_space_char(chars[start]) {
    start = start + 1
  }
  let mut end = n
  while end > start && is_space_char(chars[end - 1]) {
    end = end - 1
  }
  let out : Array[Char] = []
  for i in start..<end {
    out.push(chars[i])
  }
  String::from_array(out)
}

///|
/// Trim every field in a row.
pub fn text_trim_all(row : Array[String]) -> Array[String] {
  let out : Array[String] = []
  for cell in row {
    out.push(text_trim(cell))
  }
  out
}

///|
/// Split text on a single-character delimiter, keeping empty fields.
pub fn text_split(s : String, delim : Char) -> Array[String] {
  let out : Array[String] = []
  let buf : Array[Char] = []
  for c in s.to_array() {
    if c == delim {
      out.push(String::from_array(buf))
      buf.clear()
    } else {
      buf.push(c)
    }
  }
  out.push(String::from_array(buf))
  out
}

///|
/// Split text on any of the given delimiters.
pub fn text_split_any(s : String, delims : Array[Char]) -> Array[String] {
  let out : Array[String] = []
  let buf : Array[Char] = []
  for c in s.to_array() {
    if delims.search(c) is Some(_) {
      out.push(String::from_array(buf))
      buf.clear()
    } else {
      buf.push(c)
    }
  }
  out.push(String::from_array(buf))
  out
}

///|
/// Split into trimmed lines, dropping trailing blank lines.
pub fn text_split_lines(s : String) -> Array[String] {
  let raw = text_split(s, '\n')
  let kept : Array[String] = []
  for line in raw {
    let t = text_trim(line)
    kept.push(t)
  }
  let mut end = kept.length()
  while end > 0 && kept[end - 1].length() == 0 {
    end = end - 1
  }
  let out : Array[String] = []
  for i in 0..<end {
    out.push(kept[i])
  }
  out
}

///|
/// Collapse runs of ASCII whitespace into one space and trim the ends.
pub fn text_normalize_space(s : String) -> String {
  let out : Array[Char] = []
  let mut pending_space = false
  for c in s.to_array() {
    if is_space_char(c) {
      pending_space = true
      continue
    }
    if pending_space && out.length() > 0 {
      out.push(' ')
    }
    pending_space = false
    out.push(c)
  }
  String::from_array(out)
}

///|
/// True when the string is empty or contains only Unicode White_Space chars.
pub fn text_is_blank(s : String) -> Bool {
  for c in s.to_array() {
    if !is_unicode_whitespace_char(c) {
      return false
    }
  }
  true
}

///|
/// Number of characters (not bytes).
pub fn text_char_count(s : String) -> Int32 {
  s.char_length()
}

///|
/// Keep only characters accepted by the predicate.
pub fn text_filter(s : String, keep : (Char) -> Bool) -> String {
  let out : Array[Char] = []
  for c in s.to_array() {
    if keep(c) {
      out.push(c)
    }
  }
  String::from_array(out)
}

///|
/// Remove all ASCII whitespace characters.
pub fn text_strip_space(s : String) -> String {
  text_filter(s, fn(c) { !is_space_char(c) })
}

///|
/// Decimal string for a non-negative integer.
pub fn text_int(n : Int32) -> String {
  let digits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']
  if n <= 0 {
    return "0"
  }
  let buf : Array[Char] = []
  let mut x = n
  while x > 0 {
    buf.push(digits[x % 10])
    x = x / 10
  }
  let out : Array[Char] = []
  let mut i = buf.length()
  while i > 0 {
    i = i - 1
    out.push(buf[i])
  }
  String::from_array(out)
}
