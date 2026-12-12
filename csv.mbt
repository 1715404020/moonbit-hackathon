// CSV parsing and serialization following RFC 4180.

/// A parsed CSV document: header row plus data rows.
pub struct CsvTable {
  headers : Array[String]
  rows : Array[Array[String]]
}

/// Create an empty table.
pub fn CsvTable::new() -> CsvTable {
  { headers: [], rows: [] }
}

/// Number of data rows (excluding the header).
pub fn CsvTable::row_count(self : CsvTable) -> Int {
  self.rows.length()
}

/// Number of columns declared by the header row.
pub fn CsvTable::column_count(self : CsvTable) -> Int {
  self.headers.length()
}

/// Column names in order.
pub fn CsvTable::headers(self : CsvTable) -> Array[String] {
  self.headers
}

/// All data rows.
pub fn CsvTable::rows(self : CsvTable) -> Array[Array[String]] {
  self.rows
}

/// Read one cell, or None when either index is out of range.
pub fn CsvTable::get(self : CsvTable, row : Int, col : Int) -> String? {
  if row < 0 || row >= self.rows.length() {
    return None
  }
  let r = self.rows[row]
  if col < 0 || col >= r.length() {
    return None
  }
  Some(r[col])
}

/// Split one CSV line into fields, honouring double-quoted sections and
/// doubled quotes used to escape a literal quote.
fn parse_csv_line(line : String) -> Array[String] {
  let out : Array[String] = []
  let buf : Array[Char] = []
  let chars = line.to_array()
  let n = chars.length()
  let mut i = 0
  let mut quoted = false
  while i < n {
    let c = chars[i]
    if quoted {
      if c == '"' {
        if i + 1 < n && chars[i + 1] == '"' {
          buf.push('"')
          i = i + 2
          continue
        }
        quoted = false
        i = i + 1
        continue
      }
      buf.push(c)
      i = i + 1
      continue
    }
    if c == '"' && buf.length() == 0 {
      quoted = true
      i = i + 1
      continue
    }
    if c == ',' {
      out.push(String::from_array(buf))
      buf.clear()
      i = i + 1
      continue
    }
    buf.push(c)
    i = i + 1
  }
  out.push(String::from_array(buf))
  out
}

/// Parse CSV text into a table. The first non-blank line becomes the header.
pub fn parse_csv(text : String) -> CsvTable {
  let lines = text_split_lines(text)
  let header : Array[String] = []
  let body : Array[Array[String]] = []
  let mut seen_header = false
  for line in lines {
    let fields = parse_csv_line(line)
    if !seen_header {
      for f in fields {
        header.push(f)
      }
      seen_header = true
    } else {
      body.push(fields)
    }
  }
  { headers: header, rows: body }
}

/// Wrap a field in quotes when it contains a delimiter, quote or newline.
fn quote_csv_field(field : String) -> String {
  let needs_quote = field.contains(",") ||
    field.contains("\"") ||
    field.contains("\n") ||
    field.contains("\r")
  if !needs_quote {
    return field
  }
  let escaped = field.replace_all(old="\"", new="\"\"")
  "\"" + escaped + "\""
}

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
