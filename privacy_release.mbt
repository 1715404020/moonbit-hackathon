// Group-level privacy checks for tabular microdata, not a PII detector.
// No raw values or column names are retained in a blocked result or report.
// Existing CSV parsing and masking are baseline utilities, not the new claim.

///|
/// A release policy: declare the joint quasi-identifiers and explicit output
/// columns. k counts records, not distinct people. The caller is responsible
/// for selecting all relevant quasi-identifiers and excluding direct IDs.
pub struct KReleasePlan {
  quasi_columns : Array[String]
  output_columns : Array[String]
  k : Int32
  max_suppressed : Int32
}

///|
/// Build a plan. Configuration is validated by `release`, without throwing.
pub fn KReleasePlan::new(
  quasi_columns : Array[String],
  output_columns : Array[String],
  k : Int32,
  max_suppressed : Int32,
) -> KReleasePlan {
  {
    quasi_columns: quasi_columns.copy(),
    output_columns: output_columns.copy(),
    k,
    max_suppressed,
  }
}

///|
/// Numeric audit only. An unsuccessful outcome never holds a source table,
/// cell contents, headers, partial output, or reversible mapping.
pub struct KReleaseOutcome {
  reason : String
  csv : String?
  input_rows : Int32
  released_rows : Int32
  suppressed_rows : Int32
  small_groups : Int32
  min_released_group : Int32
}

///|
pub fn KReleaseOutcome::is_released(self : KReleaseOutcome) -> Bool {
  self.reason == "released"
}

///|
/// Stable diagnostic code, never interpolated source text.
pub fn KReleaseOutcome::reason(self : KReleaseOutcome) -> String {
  self.reason
}

///|
/// Some only after structural checks and suppression-budget checks pass.
pub fn KReleaseOutcome::csv(self : KReleaseOutcome) -> String? {
  self.csv
}

///|
pub fn KReleaseOutcome::input_rows(self : KReleaseOutcome) -> Int32 {
  self.input_rows
}

///|
pub fn KReleaseOutcome::released_rows(self : KReleaseOutcome) -> Int32 {
  self.released_rows
}

///|
pub fn KReleaseOutcome::suppressed_rows(self : KReleaseOutcome) -> Int32 {
  self.suppressed_rows
}

///|
pub fn KReleaseOutcome::small_groups(self : KReleaseOutcome) -> Int32 {
  self.small_groups
}

///|
pub fn KReleaseOutcome::min_released_group(self : KReleaseOutcome) -> Int32 {
  self.min_released_group
}

///|
pub fn KReleaseOutcome::report(self : KReleaseOutcome) -> String {
  "status=" +
  self.reason +
  "; input_rows=\{self.input_rows}; released_rows=\{self.released_rows}" +
  "; suppressed_rows=\{self.suppressed_rows}; small_groups=\{self.small_groups}" +
  "; min_released_group=\{self.min_released_group}"
}

///|
fn blocked_release(reason : String, rows : Int32) -> KReleaseOutcome {
  {
    reason,
    csv: None,
    input_rows: rows,
    released_rows: 0,
    suppressed_rows: 0,
    small_groups: 0,
    min_released_group: 0,
  }
}

///|
fn duplicate_names(names : Array[String]) -> Bool {
  let seen : Map[String, Bool] = Map([])
  for name in names {
    if seen.contains(name) {
      return true
    }
    seen[name] = true
  }
  false
}

// A length-prefixed tuple is unambiguous even when cells contain delimiters,
// embedded newlines, colons, quotes or Unicode. It is not a hash or token.

///|
fn privacy_tuple(row : Array[String], indices : Array[Int32]) -> String {
  let parts : Array[String] = []
  for index in indices {
    let cell = row[index]
    parts.push("\{cell.length()}:" + cell)
  }
  parts.join("")
}

///|
/// Fail-closed release of an already parsed table. Does not certify CSV syntax
/// or anonymity outside the declared quasi-identifiers. Entire classes with
/// fewer than k records are suppressed; no individual class is partly kept.
pub fn KReleasePlan::release(
  self : KReleasePlan,
  table : CsvTable,
) -> KReleaseOutcome {
  let n = table.row_count()
  if self.k < 2 ||
    self.max_suppressed < 0 ||
    self.quasi_columns.is_empty() ||
    self.output_columns.is_empty() {
    return blocked_release("invalid_plan", n)
  }
  if duplicate_names(self.quasi_columns) || duplicate_names(self.output_columns) {
    return blocked_release("duplicate_plan_column", n)
  }
  let headers = table.headers()
  if headers.is_empty() || headers.any(text_is_blank) {
    return blocked_release("empty_header", n)
  }
  if duplicate_names(headers) {
    return blocked_release("duplicate_header", n)
  }
  let qi : Array[Int32] = []
  for name in self.quasi_columns {
    match headers.search(name) {
      None => return blocked_release("missing_quasi_column", n)
      Some(index) => qi.push(index)
    }
    if !self.output_columns.contains(name) {
      return blocked_release("quasi_column_not_exported", n)
    }
  }
  let output_indices : Array[Int32] = []
  for name in self.output_columns {
    match headers.search(name) {
      None => return blocked_release("missing_output_column", n)
      Some(index) => output_indices.push(index)
    }
  }
  if n == 0 {
    return blocked_release("empty_dataset", n)
  }
  let groups : Map[String, Int32] = Map([])
  let keys : Array[String] = []
  for row in table.rows() {
    if row.length() != headers.length() {
      return blocked_release("ragged_row", n)
    }
    for index in qi {
      if text_is_blank(row[index]) {
        return blocked_release("blank_quasi_value", n)
      }
    }
    let key = privacy_tuple(row, qi)
    groups[key] = groups.get_or_default(key, 0) + 1
    keys.push(key)
  }
  let mut small_groups = 0
  let mut suppressed = 0
  let mut minimum = n + 1
  for _, size in groups {
    if size < self.k {
      small_groups = small_groups + 1
      suppressed = suppressed + size
    } else if size < minimum {
      minimum = size
    }
  }
  let remaining = n - suppressed
  let minimum = if remaining == 0 { 0 } else { minimum }
  let reason = if suppressed > self.max_suppressed {
    "suppression_budget_exceeded"
  } else if remaining == 0 {
    "no_rows_remaining"
  } else {
    "released"
  }
  if reason != "released" {
    return {
      reason,
      csv: None,
      input_rows: n,
      released_rows: 0,
      suppressed_rows: suppressed,
      small_groups,
      min_released_group: 0,
    }
  }
  let rows : Array[Array[String]] = []
  for i in 0..<n {
    if groups.get_or_default(keys[i], 0) >= self.k {
      let row : Array[String] = []
      for j in output_indices {
        row.push(table.rows()[i][j])
      }
      rows.push(row)
    }
  }
  {
    reason,
    csv: Some(serialize_csv({ headers: self.output_columns.copy(), rows, })),
    input_rows: n,
    released_rows: remaining,
    suppressed_rows: suppressed,
    small_groups,
    min_released_group: minimum,
  }
}
