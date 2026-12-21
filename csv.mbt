// CSV parsing and serialization following RFC 4180.

///|
/// A parsed CSV document: header row plus data rows.
pub struct CsvTable {
  headers : Array[String]
  rows : Array[Array[String]]
}

///|
/// Create an empty table.
pub fn CsvTable::new() -> CsvTable {
  { headers: [], rows: [], }
}

///|
/// Number of data rows (excluding the header).
pub fn CsvTable::row_count(self : CsvTable) -> Int32 {
  self.rows.length()
}

///|
/// Number of columns declared by the header row.
pub fn CsvTable::column_count(self : CsvTable) -> Int32 {
  self.headers.length()
}

///|
/// Column names in order.
pub fn CsvTable::headers(self : CsvTable) -> Array[String] {
  self.headers
}

///|
/// All data rows.
pub fn CsvTable::rows(self : CsvTable) -> Array[Array[String]] {
  self.rows
}

///|
/// Read one cell, or None when either index is out of range.
pub fn CsvTable::get(self : CsvTable, row : Int32, col : Int32) -> String? {
  if row < 0 || row >= self.rows.length() {
    return None
  }
  let r = self.rows[row]
  if col < 0 || col >= r.length() {
    return None
  }
  Some(r[col])
}

///|
/// Push a completed field onto the row.
fn push_csv_field(row : Array[String], buf : Array[Char]) -> Unit {
  row.push(String::from_array(buf))
  buf.clear()
}

///|
/// Push a completed row into the rows array.
fn push_csv_row(rows : Array[Array[String]], row : Array[String]) -> Unit {
  let copy : Array[String] = []
  for cell in row {
    copy.push(cell)
  }
  rows.push(copy)
  row.clear()
}

///|
/// Parse RFC 4180 CSV text into a table.
///
/// Handles quoted fields with embedded commas, doubled quotes, and embedded
/// newlines (LF / CRLF / lone CR), so a quoted field may span multiple
/// physical lines. The first record becomes the header row.
pub fn parse_csv(text : String) -> CsvTable {
  let rows : Array[Array[String]] = []
  let cur : Array[String] = []
  let buf : Array[Char] = []
  let mut in_quotes = false
  let mut field_start = true
  let chars = text.to_array()
  let n = chars.length()
  let mut i = 0
  while i < n {
    let c = chars[i]
    if in_quotes {
      if c == '"' {
        if i + 1 < n && chars[i + 1] == '"' {
          buf.push('"')
          i = i + 2
          continue
        }
        in_quotes = false
        i = i + 1
        continue
      }
      buf.push(c)
      i = i + 1
      continue
    }
    if c == '"' && field_start {
      in_quotes = true
      field_start = false
      i = i + 1
      continue
    }
    if c == ',' {
      push_csv_field(cur, buf)
      field_start = true
      i = i + 1
      continue
    }
    if c == '\n' || c == '\r' {
      if c == '\r' && i + 1 < n && chars[i + 1] == '\n' {
        i = i + 1
      }
      push_csv_field(cur, buf)
      push_csv_row(rows, cur)
      field_start = true
      i = i + 1
      continue
    }
    buf.push(c)
    field_start = false
    i = i + 1
  }
  // A closed empty quoted field still starts a record even though it adds no
  // characters to `buf` and no completed fields to `cur`. A trailing delimiter
  // outside quotes also completes an empty field. If a quote is still open at
  // EOF, discard that incomplete final record instead of treating prior fields
  // as proof that the row was complete.
  if !in_quotes && (cur.length() > 0 || buf.length() > 0 || !field_start) {
    push_csv_field(cur, buf)
    push_csv_row(rows, cur)
  }
  let header : Array[String] = []
  let body : Array[Array[String]] = []
  let mut seen_header = false
  for row in rows {
    if !seen_header {
      for f in row {
        header.push(f)
      }
      seen_header = true
    } else {
      body.push(row)
    }
  }
  { headers: header, rows: body, }
}

///|
/// Wrap an empty field or one containing a delimiter, quote or newline.
fn quote_csv_field(field : String) -> String {
  // Quote empty fields so a one-column empty record remains distinguishable
  // from a trailing record separator and survives parse/serialize round trips.
  let needs_quote = field.length() == 0 ||
    field.contains(",") ||
    field.contains("\"") ||
    field.contains("\n") ||
    field.contains("\r")
  if !needs_quote {
    return field
  }
  let escaped = field.replace_all(old="\"", new="\"\"")
  "\"" + escaped + "\""
}

///|
/// Serialize a table back to CSV text with CRLF line endings.
pub fn serialize_csv(table : CsvTable) -> String {
  let parts : Array[String] = []
  let header_parts : Array[String] = []
  for h in table.headers() {
    header_parts.push(quote_csv_field(h))
  }
  parts.push(header_parts.join(","))
  for row in table.rows() {
    let cells : Array[String] = []
    for cell in row {
      cells.push(quote_csv_field(cell))
    }
    parts.push(cells.join(","))
  }
  parts.join("\r\n")
}
