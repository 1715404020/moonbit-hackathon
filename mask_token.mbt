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

/// One original value and the token that stands in for it.
struct TokenEntry {
  original : String
  token : String
}

/// Decimal string for a non-negative Int.
fn token_int_to_string(n : Int) -> String {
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

/// Token already assigned to `value`, or None when it is new.
fn lookup_token(entries : Array[TokenEntry], value : String) -> String? {
  for e in entries {
    if e.original == value {
      return Some(e.token)
    }
  }
  None
}

/// A reversible original -> token mapping.
pub struct TokenMap {
  prefix : String
  entries : Array[TokenEntry]
}

/// Build a map covering every distinct non-blank value of one column, in the
/// order the values first appear. The same value always gets the same token.
pub fn TokenMap::from_column(
  prefix : String,
  table : CsvTable,
  column : String
) -> TokenMap {
  let entries : Array[TokenEntry] = []
  match table.headers().search(column) {
    None => ()
    Some(j) => {
      for row in table.rows() {
        if j < row.length() {
          let value = row[j]
          if !text_is_blank(value) {
            match lookup_token(entries, value) {
              None => {
                let token = prefix + "-" + token_int_to_string(entries.length() + 1)
                entries.push({ original: value, token })
              }
              Some(_) => ()
            }
          }
        }
      }
    }
  }
  { prefix, entries }
}

/// The prefix used for generated tokens.
pub fn TokenMap::prefix(self : TokenMap) -> String {
  self.prefix
}

/// Number of distinct values in the map.
pub fn TokenMap::size(self : TokenMap) -> Int {
  self.entries.length()
}

/// Token standing in for `value`, or None when the value is unknown.
pub fn TokenMap::token_of(self : TokenMap, value : String) -> String? {
  lookup_token(self.entries, value)
}

/// Original value behind `token`, or None when the token is unknown.
pub fn TokenMap::original_of(self : TokenMap, token : String) -> String? {
  for e in self.entries {
    if e.token == token {
      return Some(e.original)
    }
  }
  None
}

/// Replace every non-blank value of `column` with its token. Unknown values and
/// blank cells are left untouched. A column that does not exist leaves the table
/// unchanged, matching the behaviour of `mask_column`.
pub fn TokenMap::apply(self : TokenMap, table : CsvTable, column : String) -> CsvTable {
  let headers = table.headers()
  match headers.search(column) {
    None => table
    Some(j) => {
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
      { headers, rows: new_rows }
    }
  }
}

/// Put the original values back in `column`, reversing `apply`. Cells that are
/// not known tokens are left untouched.
pub fn TokenMap::restore(self : TokenMap, table : CsvTable, column : String) -> CsvTable {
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
      { headers, rows: new_rows }
    }
  }
}

/// Render a summary of the map. Only the prefix and the number of distinct
/// values are reported, so the summary itself carries no sensitive data.
pub fn TokenMap::report_markdown(self : TokenMap) -> String {
  let mut out = "# Tokenization report\n\n"
  out = out + "- prefix: " + self.prefix + "\n"
  out = out + "- distinct values replaced: " + token_int_to_string(self.entries.length()) + "\n"
  out
}
