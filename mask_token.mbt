// Reversible de-identification.
//
// Masking destroys information: `13812345678` becomes `138****5678` and cannot
// come back. That is the right default for data leaving the company, but it
// breaks two things that analysts need — grouping rows by the same person, and
// reconciling the result against the source afterwards.
//
// Tokenization replaces each distinct value with a stable opaque token and
// keeps the mapping, so the same phone number always becomes the same token,
// and the original can be restored when the mapping is at hand.

///|
/// One original value and the token that stands in for it.
struct TokenEntry {
  original : String
  token : String
}

///|
/// Token already assigned to `value`, or None when it is new.
fn lookup_token(entries : Array[TokenEntry], value : String) -> String? {
  for e in entries {
    if e.original == value {
      return Some(e.token)
    }
  }
  None
}

///|
/// A reversible original -> token mapping.
pub struct TokenMap {
  prefix : String
  entries : Array[TokenEntry]
}

///|
/// Build a map covering every distinct non-blank value of one column, in the
/// order the values first appear. The same value always gets the same token.
pub fn TokenMap::from_column(
  prefix : String,
  table : CsvTable,
  column : String,
) -> TokenMap {
  let entries : Array[TokenEntry] = []
  match table.headers().search(column) {
    None => ()
    Some(j) =>
      for row in table.rows() {
        if j < row.length() {
          let value = row[j]
          if !text_is_blank(value) {
            match lookup_token(entries, value) {
              None => {
                let token = prefix + "-" + text_int(entries.length() + 1)
                entries.push({ original: value, token, })
              }
              Some(_) => ()
            }
          }
        }
      }
  }
  { prefix, entries, }
}

///|
/// The prefix used for generated tokens.
pub fn TokenMap::prefix(self : TokenMap) -> String {
  self.prefix
}

///|
/// Number of distinct values in the map.
pub fn TokenMap::size(self : TokenMap) -> Int32 {
  self.entries.length()
}

///|
/// Token standing in for `value`, or None when the value is unknown.
pub fn TokenMap::token_of(self : TokenMap, value : String) -> String? {
  lookup_token(self.entries, value)
}

///|
/// Original value behind `token`, or None when the token is unknown.
pub fn TokenMap::original_of(self : TokenMap, token : String) -> String? {
  for e in self.entries {
    if e.token == token {
      return Some(e.original)
    }
  }
  None
}

///|
/// Replace every non-blank value of `column` with its token. Unknown values and
/// blank cells are left untouched. Returns None if the target header is
/// duplicated or an unknown cell equals a token in this map, because either
/// case would make the returned table unsafe to restore. A missing column
/// returns Some of the unchanged table.
pub fn TokenMap::apply(
  self : TokenMap,
  table : CsvTable,
  column : String,
) -> CsvTable? {
  let headers = table.headers()
  match headers.search(column) {
    None => Some(table)
    Some(j) => {
      let mut header_count = 0
      for header in headers {
        if header == column {
          header_count = header_count + 1
        }
      }
      if header_count > 1 {
        return None
      }
      for row in table.rows() {
        if j < row.length() {
          let value = row[j]
          if self.token_of(value) is None && self.original_of(value) is Some(_) {
            return None
          }
        }
      }
      let new_rows : Array[Array[String]] = []
      for row in table.rows() {
        let copy : Array[String] = []
        for i in 0..<row.length() {
          if i == j {
            match self.token_of(row[i]) {
              Some(token) => copy.push(token)
              None => copy.push(row[i])
            }
          } else {
            copy.push(row[i])
          }
        }
        new_rows.push(copy)
      }
      Some({ headers, rows: new_rows, })
    }
  }
}

///|
/// Put the original values back in `column`, reversing a successful `apply`.
/// Cells that are not known tokens are left untouched. Do not use this on
/// arbitrary input tables, where a raw value could be mistaken for a token.
pub fn TokenMap::restore(
  self : TokenMap,
  table : CsvTable,
  column : String,
) -> CsvTable {
  let headers = table.headers()
  match headers.search(column) {
    None => table
    Some(j) => {
      let new_rows : Array[Array[String]] = []
      for row in table.rows() {
        let copy : Array[String] = []
        for i in 0..<row.length() {
          if i == j {
            match self.original_of(row[i]) {
              Some(original) => copy.push(original)
              None => copy.push(row[i])
            }
          } else {
            copy.push(row[i])
          }
        }
        new_rows.push(copy)
      }
      { headers, rows: new_rows, }
    }
  }
}

///|
/// Render a summary of the map. Only the prefix and the number of distinct
/// values are reported, so the summary itself carries no sensitive data.
pub fn TokenMap::report_markdown(self : TokenMap) -> String {
  let mut out = "# Tokenization report\n\n"
  out = out + "- prefix: " + self.prefix + "\n"
  out = out +
    "- distinct values replaced: " +
    text_int(self.entries.length()) +
    "\n"
  out
}

///|
/// True when entries form a one-to-one original/token mapping.
fn token_entries_unique(entries : Array[TokenEntry]) -> Bool {
  let originals : Map[String, Bool] = Map([])
  let tokens : Map[String, Bool] = Map([])
  for e in entries {
    if text_is_blank(e.original) ||
      text_is_blank(e.token) ||
      originals.contains(e.original) ||
      tokens.contains(e.token) {
      return false
    }
    originals[e.original] = true
    tokens[e.token] = true
  }
  true
}

///|
/// Build a map from explicit entries, e.g. ones restored from a file. Rejects
/// blank originals/tokens and duplicate originals/tokens because they make
/// tokenization or restoration ambiguous.
pub fn TokenMap::from_entries(
  prefix : String,
  entries : Array[(String, String)],
) -> TokenMap? {
  let built : Array[TokenEntry] = []
  for e in entries {
    built.push({ original: e.0, token: e.1, })
  }
  if token_entries_unique(built) {
    Some({ prefix, entries: built, })
  } else {
    None
  }
}

///|
/// Escape a string for embedding inside a JSON string literal.
/// Control characters below 0x20 are written as JSON Unicode escapes.
fn json_escape(s : String) -> String {
  let out : Array[Char] = []
  let hex = [
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'A', 'B', 'C', 'D', 'E', 'F',
  ]
  for c in s.to_array() {
    match c {
      '"' => {
        out.push('\\')
        out.push('"')
      }
      '\\' => {
        out.push('\\')
        out.push('\\')
      }
      '\n' => {
        out.push('\\')
        out.push('n')
      }
      '\r' => {
        out.push('\\')
        out.push('r')
      }
      '\t' => {
        out.push('\\')
        out.push('t')
      }
      _ =>
        if c < ' ' {
          let code = c.to_int()
          out.push('\\')
          out.push('u')
          out.push('0')
          out.push('0')
          out.push(hex[code / 16])
          out.push(hex[code % 16])
        } else {
          out.push(c)
        }
    }
  }
  String::from_array(out)
}

///|
fn json_hex_value(c : Char) -> Int32 {
  if c >= '0' && c <= '9' {
    c.to_int() - '0'.to_int()
  } else if c >= 'a' && c <= 'f' {
    c.to_int() - 'a'.to_int() + 10
  } else if c >= 'A' && c <= 'F' {
    c.to_int() - 'A'.to_int() + 10
  } else {
    -1
  }
}

///|
fn json_control_char(code : Int32) -> Char {
  let controls = [
    '\u{0000}', '\u{0001}', '\u{0002}', '\u{0003}', '\u{0004}', '\u{0005}', '\u{0006}',
    '\u{0007}', '\b', '\t', '\n', '\u{000B}', '\u{000C}', '\r', '\u{000E}', '\u{000F}',
    '\u{0010}', '\u{0011}', '\u{0012}', '\u{0013}', '\u{0014}', '\u{0015}', '\u{0016}',
    '\u{0017}', '\u{0018}', '\u{0019}', '\u{001A}', '\u{001B}', '\u{001C}', '\u{001D}',
    '\u{001E}', '\u{001F}',
  ]
  controls[code]
}

///|
fn skip_ws(cs : Array[Char], start : Int32) -> Int32 {
  let mut i = start
  while i < cs.length() {
    let c = cs[i]
    if c == ' ' || c == '\t' || c == '\n' || c == '\r' {
      i = i + 1
    } else {
      break
    }
  }
  i
}

///|
fn parse_json_string(cs : Array[Char], start : Int32) -> (String, Int32)? {
  if start >= cs.length() || cs[start] != '"' {
    return None
  }
  let out : Array[Char] = []
  let mut i = start + 1
  while i < cs.length() {
    let c = cs[i]
    if c == '"' {
      return Some((String::from_array(out), i + 1))
    } else if c == '\\' {
      if i + 1 >= cs.length() {
        return None
      }
      let e = cs[i + 1]
      match e {
        '"' => {
          out.push('"')
          i = i + 2
        }
        '\\' => {
          out.push('\\')
          i = i + 2
        }
        '/' => {
          out.push('/')
          i = i + 2
        }
        'n' => {
          out.push('\n')
          i = i + 2
        }
        'r' => {
          out.push('\r')
          i = i + 2
        }
        't' => {
          out.push('\t')
          i = i + 2
        }
        'u' => {
          if i + 5 >= cs.length() || cs[i + 2] != '0' || cs[i + 3] != '0' {
            return None
          }
          let high = json_hex_value(cs[i + 4])
          let low = json_hex_value(cs[i + 5])
          if high < 0 || low < 0 {
            return None
          }
          let code = high * 16 + low
          if code >= 32 {
            return None
          }
          out.push(json_control_char(code))
          i = i + 6
        }
        _ => return None
      }
    } else {
      if c < ' ' {
        return None
      }
      out.push(c)
      i = i + 1
    }
  }
  None
}

///|
/// Serialize the token map to a single-line JSON document:
/// `{"prefix":"PHONE","entries":[["13812345678","PHONE-1"], ...]}`.
///
/// The output contains the original values, so store it with the same care as
/// the source data. It exists so the mapping can be persisted and reused for
/// later reconciliation without keeping the whole clear-text table around.
pub fn TokenMap::to_json(self : TokenMap) -> String {
  let mut out = "{\"prefix\":\"" + json_escape(self.prefix) + "\",\"entries\":["
  for i in 0..<self.entries.length() {
    if i > 0 {
      out = out + ","
    }
    let e = self.entries[i]
    out = out +
      "[\"" +
      json_escape(e.original) +
      "\",\"" +
      json_escape(e.token) +
      "\"]"
  }
  out + "]}"
}

///|
/// Parse a document produced by `to_json`. Returns `None` on malformed input or
/// blank/duplicate originals or tokens; never throws.
pub fn TokenMap::from_json(json : String) -> TokenMap? {
  let cs = json.to_array()
  let n = cs.length()
  let i0 = skip_ws(cs, 0)
  if i0 >= n || cs[i0] != '{' {
    return None
  }
  let i1 = skip_ws(cs, i0 + 1)
  match parse_json_string(cs, i1) {
    None => None
    Some((key1, i2)) => {
      if key1 != "prefix" {
        return None
      }
      let i3 = skip_ws(cs, i2)
      if i3 >= n || cs[i3] != ':' {
        return None
      }
      match parse_json_string(cs, skip_ws(cs, i3 + 1)) {
        None => None
        Some((prefix, i4)) => {
          let i5 = skip_ws(cs, i4)
          if i5 >= n || cs[i5] != ',' {
            return None
          }
          match parse_json_string(cs, skip_ws(cs, i5 + 1)) {
            None => None
            Some((key2, i6)) => {
              if key2 != "entries" {
                return None
              }
              let i7 = skip_ws(cs, i6)
              if i7 >= n || cs[i7] != ':' {
                return None
              }
              let i8 = skip_ws(cs, i7 + 1)
              if i8 >= n || cs[i8] != '[' {
                return None
              }
              let mut i = skip_ws(cs, i8 + 1)
              let entries : Array[TokenEntry] = []
              let mut expect_item = true
              let mut done = false
              while !done {
                let j = skip_ws(cs, i)
                if j >= n {
                  return None
                }
                if cs[j] == ']' {
                  if expect_item && entries.length() > 0 {
                    return None
                  }
                  i = j + 1
                  done = true
                } else if !expect_item && cs[j] == ',' {
                  i = j + 1
                  expect_item = true
                } else if expect_item && cs[j] == '[' {
                  let j2 = skip_ws(cs, j + 1)
                  match parse_json_string(cs, j2) {
                    None => return None
                    Some((original, k1)) => {
                      let k2 = skip_ws(cs, k1)
                      if k2 >= n || cs[k2] != ',' {
                        return None
                      }
                      match parse_json_string(cs, skip_ws(cs, k2 + 1)) {
                        None => return None
                        Some((token, k3)) => {
                          let k4 = skip_ws(cs, k3)
                          if k4 >= n || cs[k4] != ']' {
                            return None
                          }
                          entries.push({ original, token, })
                          i = k4 + 1
                          expect_item = false
                        }
                      }
                    }
                  }
                } else {
                  return None
                }
              }
              let iEnd = skip_ws(cs, i)
              if iEnd < n && cs[iEnd] == '}' && skip_ws(cs, iEnd + 1) == n {
                if token_entries_unique(entries) {
                  Some({ prefix, entries, })
                } else {
                  None
                }
              } else {
                None
              }
            }
          }
        }
      }
    }
  }
}
