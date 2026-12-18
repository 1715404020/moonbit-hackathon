// Schema validation for tabular data.

///|
/// Column type constraint, represented by a tag string.
/// Valid tags: "any", "required", "integer".
pub type ColType = String

///|
/// A column that accepts any value.
pub fn col_any() -> ColType {
  "any"
}

///|
/// A column that must contain non-blank text.
pub fn col_required() -> ColType {
  "required"
}

///|
/// A column that must contain an integer.
pub fn col_integer() -> ColType {
  "integer"
}

///|
/// One column definition: a name plus the constraint applied to its cells.
pub struct Column {
  name : String
  kind : ColType
}

///|
/// A single row-level validation problem.
pub struct RowError {
  row : Int32
  column : String
  message : String
}

///|
/// Build a column definition.
pub fn Column::new(name : String, kind : ColType) -> Column {
  { name, kind, }
}

///|
/// The 1-based CSV record index, counting the header as record 1.
/// This is not a physical source line number when quoted fields contain
/// embedded newlines. Row 0 means a header-level problem (e.g. a missing column).
pub fn RowError::row(self : RowError) -> Int32 {
  self.row
}

///|
/// The column name this error refers to.
pub fn RowError::column(self : RowError) -> String {
  self.column
}

///|
/// A human-readable description of the problem.
pub fn RowError::message(self : RowError) -> String {
  self.message
}

///|
/// An ordered list of column constraints.
pub struct Schema {
  columns : Array[Column]
}

///|
/// Build a schema from column definitions.
pub fn Schema::new(columns : Array[Column]) -> Schema {
  { columns, }
}

///|
/// True when the text parses as an optionally-signed decimal integer.
pub fn is_integer_text(s : String) -> Bool {
  let t = text_trim(s)
  if t.length() == 0 {
    return false
  }
  let chars = t.to_array()
  let mut i = 0
  if chars[0] == '-' || chars[0] == '+' {
    i = 1
  }
  if i >= chars.length() {
    return false
  }
  let mut ok = true
  while i < chars.length() {
    let c = chars[i]
    if c < '0' || c > '9' {
      ok = false
      break
    }
    i = i + 1
  }
  ok
}

///|
/// Validate the table against this schema, collecting every violation.
///
/// Checks, in order:
/// 1. Ragged rows — any data row whose cell count differs from the header
///    count is reported once, with its 1-based record index (header is 1).
/// 2. Columns required by the schema but absent from the header.
/// 3. Per-cell constraints (`required`, `integer`) for every data row.
pub fn Schema::validate(self : Schema, table : CsvTable) -> Array[RowError] {
  let errors : Array[RowError] = []
  let header = table.headers()
  let expected = table.column_count()
  let rows = table.rows()
  // Ragged rows: cell count must match the header width.
  for i in 0..<rows.length() {
    let got = rows[i].length()
    if got != expected {
      errors.push({
        row: i + 2,
        column: "",
        message: "row has \{got} cells but header declares \{expected}",
      })
    }
  }
  // Columns required by the schema but absent from the data.
  for col in self.columns {
    if header.search(col.name) is None {
      errors.push({
        row: 0,
        column: col.name,
        message: "missing column in header",
      })
    }
  }
  for i in 0..<rows.length() {
    let row = rows[i]
    for col in self.columns {
      match header.search(col.name) {
        None => ()
        Some(j) => {
          let value = if j < row.length() { row[j] } else { "" }
          if col.kind == "required" {
            if text_is_blank(value) {
              errors.push({
                row: i + 2,
                column: col.name,
                message: "required value is blank",
              })
            }
          } else if col.kind == "integer" {
            if !is_integer_text(value) {
              errors.push({
                row: i + 2,
                column: col.name,
                message: "value is not an integer",
              })
            }
          }
        }
      }
    }
  }
  errors
}

///|
/// True when no violations were found.
pub fn Schema::is_valid(self : Schema, table : CsvTable) -> Bool {
  self.validate(table).length() == 0
}

///|
/// Number of violations found.
pub fn Schema::error_count(self : Schema, table : CsvTable) -> Int32 {
  self.validate(table).length()
}
