// Policy-driven masking.
//
// Applying one masker to one column is easy; doing it for a whole export
// without silently protecting nothing is the part that goes wrong in practice.
// A policy binds columns to maskers, validates each cell against the format the
// column claims to hold, and returns an audit trail that never echoes an
// original value.

///|
/// What happened to one cell while a policy was applied.
pub struct MaskResult {
  value : String
  applied : Bool
  reason : String
}

///|
/// The resulting cell value.
pub fn MaskResult::value(self : MaskResult) -> String {
  self.value
}

///|
/// True when the value was replaced by a mask.
pub fn MaskResult::applied(self : MaskResult) -> Bool {
  self.applied
}

///|
/// Why the value was left alone; empty when `applied` is true.
pub fn MaskResult::reason(self : MaskResult) -> String {
  self.reason
}

///|
/// One rule: mask every cell of `column` with `masker`, but only after
/// `validator` confirms the cell really holds that kind of value.
pub struct MaskRule {
  column : String
  label : String
  validator : (String) -> Bool
  masker : (String) -> String
}

///|
/// The column this rule targets.
pub fn MaskRule::column(self : MaskRule) -> String {
  self.column
}

///|
/// Human-readable rule name used in the audit trail.
pub fn MaskRule::label(self : MaskRule) -> String {
  self.label
}

///|
/// Build a rule.
pub fn MaskRule::new(
  column : String,
  label : String,
  validator : (String) -> Bool,
  masker : (String) -> String,
) -> MaskRule {
  { column, label, validator, masker, }
}

///|
/// A set of rules plus the behaviour for cells that fail their validator.
pub struct MaskPolicy {
  rules : Array[MaskRule]
  strict : Bool
}

///|
/// Build a lenient policy: a cell that fails its validator is masked anyway,
/// which is the historical behaviour.
pub fn MaskPolicy::new(rules : Array[MaskRule]) -> MaskPolicy {
  { rules, strict: false, }
}

///|
/// Return a copy of this policy in strict mode: a cell that fails its
/// validator is left untouched and counted as invalid, so a placeholder is
/// never silently reported as "masked".
pub fn MaskPolicy::with_strict(self : MaskPolicy) -> MaskPolicy {
  { rules: self.rules, strict: true, }
}

///|
/// True when the policy runs in strict mode.
pub fn MaskPolicy::is_strict(self : MaskPolicy) -> Bool {
  self.strict
}

///|
/// The rules of this policy.
pub fn MaskPolicy::rules(self : MaskPolicy) -> Array[MaskRule] {
  self.rules
}

///|
/// Per-column summary produced while applying a policy.
pub struct ColumnMaskAudit {
  column : String
  label : String
  masked : Int32
  blank : Int32
  invalid : Int32
  missing : Bool
  ambiguous : Bool
}

///|
/// The column this audit line covers.
pub fn ColumnMaskAudit::column(self : ColumnMaskAudit) -> String {
  self.column
}

///|
/// How many cells were replaced by a mask.
pub fn ColumnMaskAudit::masked(self : ColumnMaskAudit) -> Int32 {
  self.masked
}

///|
/// How many cells were empty and therefore skipped.
pub fn ColumnMaskAudit::blank(self : ColumnMaskAudit) -> Int32 {
  self.blank
}

///|
/// How many cells failed their validator. In lenient mode these cells are
/// also counted in `masked`, because they were masked despite the mismatch.
pub fn ColumnMaskAudit::invalid(self : ColumnMaskAudit) -> Int32 {
  self.invalid
}

///|
/// True when the rule named a column the table does not have.
pub fn ColumnMaskAudit::missing(self : ColumnMaskAudit) -> Bool {
  self.missing
}

///|
/// True when more than one header has the rule's target name.
pub fn ColumnMaskAudit::ambiguous(self : ColumnMaskAudit) -> Bool {
  self.ambiguous
}

///|
/// The masked table plus the audit trail.
pub struct MaskOutcome {
  table : CsvTable
  audit : Array[ColumnMaskAudit]
}

///|
/// The masked table.
pub fn MaskOutcome::table(self : MaskOutcome) -> CsvTable {
  self.table
}

///|
/// One audit line per rule, in the order the rules were declared.
pub fn MaskOutcome::audit(self : MaskOutcome) -> Array[ColumnMaskAudit] {
  self.audit
}

///|
/// True when every rule has a unique target column and no values were invalid.
pub fn MaskOutcome::is_clean(self : MaskOutcome) -> Bool {
  for line in self.audit {
    if line.invalid > 0 || line.missing || line.ambiguous {
      return false
    }
  }
  true
}

///|
/// Total number of cells that were masked.
pub fn MaskOutcome::masked_cells(self : MaskOutcome) -> Int32 {
  let mut total = 0
  for line in self.audit {
    total = total + line.masked
  }
  total
}

///|
/// Mask one cell according to a rule and a mode. Never throws: the caller
/// learns what happened from the returned `MaskResult`.
pub fn mask_cell(rule : MaskRule, raw : String, strict : Bool) -> MaskResult {
  if text_is_blank(raw) {
    return { value: raw, applied: false, reason: "blank", }
  }
  if (rule.validator)(raw) {
    return { value: (rule.masker)(raw), applied: true, reason: "", }
  }
  if strict {
    return { value: raw, applied: false, reason: "invalid " + rule.label, }
  }
  return {
    value: (rule.masker)(raw),
    applied: true,
    reason: "invalid " + rule.label,
  }
}

///|
/// Apply every rule of this policy to the table.
pub fn MaskPolicy::apply(self : MaskPolicy, table : CsvTable) -> MaskOutcome {
  let headers = table.headers()
  let new_rows : Array[Array[String]] = []
  for row in table.rows() {
    let copy : Array[String] = []
    for cell in row {
      copy.push(cell)
    }
    new_rows.push(copy)
  }
  let audit : Array[ColumnMaskAudit] = []
  for rule in self.rules {
    let mut header_count = 0
    let mut header_index = 0
    for i in 0..<headers.length() {
      if headers[i] == rule.column {
        header_count = header_count + 1
        header_index = i
      }
    }
    match header_count {
      0 =>
        audit.push({
          column: rule.column,
          label: rule.label,
          masked: 0,
          blank: 0,
          invalid: 0,
          missing: true,
          ambiguous: false,
        })
      1 => {
        let j = header_index
        let mut masked = 0
        let mut blank = 0
        let mut invalid = 0
        for r in 0..<new_rows.length() {
          let row = new_rows[r]
          if j >= row.length() {
            blank = blank + 1
          } else {
            let result = mask_cell(rule, row[j], self.strict)
            row[j] = result.value
            if result.reason == "blank" {
              blank = blank + 1
            } else if result.reason != "" {
              // The cell failed its validator. In strict mode it is left
              // untouched; in lenient mode it is masked anyway. Either way the
              // audit records it so a placeholder never looks protected.
              invalid = invalid + 1
              if result.applied {
                masked = masked + 1
              }
            } else {
              masked = masked + 1
            }
          }
        }
        audit.push({
          column: rule.column,
          label: rule.label,
          masked,
          blank,
          invalid,
          missing: false,
          ambiguous: false,
        })
      }
      _ =>
        audit.push({
          column: rule.column,
          label: rule.label,
          masked: 0,
          blank: 0,
          invalid: 0,
          missing: false,
          ambiguous: true,
        })
    }
  }
  { table: { headers, rows: new_rows, }, audit, }
}

///|
/// Render the audit trail as a Markdown table. Only counts are reported; no
/// original value ever appears in the output.
pub fn MaskOutcome::report_markdown(self : MaskOutcome) -> String {
  let mut out = "# Masking report\n\n"
  out = out + "| column | rule | masked | blank | invalid | status |\n"
  out = out + "| --- | --- | --- | --- | --- | --- |\n"
  for line in self.audit {
    let status = if line.missing {
      "column missing"
    } else if line.ambiguous {
      "duplicate columns"
    } else if line.invalid > 0 {
      "invalid values"
    } else {
      "ok"
    }
    let row = "| " +
      line.column +
      " | " +
      line.label +
      " | \{line.masked}" +
      " | \{line.blank}" +
      " | \{line.invalid}" +
      " | " +
      status +
      " |\n"
    out = out + row
  }
  out
}
