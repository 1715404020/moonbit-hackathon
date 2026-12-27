// Browser demo bridge for MBT DataKit.
//
// This package holds NO privacy logic. Every count and CSV shown by the demo
// page comes from the library's public release APIs below, so the interactive
// page and the CLI examples run the same implementation.
//
// Wire protocol (plain C ABI, works from JS without a JS runtime):
//   web_reset()                  clear the pending request
//   web_push(codepoint)          append one Unicode scalar as UTF-8
//   web_request_len()            pending request byte length
//   web_run_<mode>() -> i32      run; returns 0 on success, else error code
//   web_out_len() -> i32         response byte length
//   web_out_byte(i) -> i32       response byte at index i (UTF-8)
//
// Request body is a flat JSON object; the tiny scanner below accepts exactly
// the shapes this page sends (strings, integers and string arrays). It does no
// privacy computation and never echoes malformed input into a response.

///|
let request_buf : StringBuilder = StringBuilder()

///|
let output_ref : Ref[Bytes] = Ref(b"")

///|
let error_ref : Ref[Int32] = Ref(0)

///|
#export_name("web_reset")
pub fn web_reset() -> Unit {
  request_buf.reset()
  output_ref.val = b""
  error_ref.val = 0
}

///|
#export_name("web_push")
pub fn web_push(code_point : Int32) -> Unit {
  if code_point.to_char() is Some(ch) {
    request_buf.write_char(ch)
  }
}

///|
#export_name("web_request_len")
pub fn web_request_len() -> Int32 {
  @utf8.encode(request_buf.to_string()).length()
}

///|
#export_name("web_out_len")
pub fn web_out_len() -> Int32 {
  output_ref.val.length()
}

///|
#export_name("web_out_byte")
pub fn web_out_byte(index : Int32) -> Int32 {
  let b = output_ref.val
  if index >= 0 && index < b.length() {
    b[index].to_int()
  } else {
    0
  }
}

///|
#export_name("web_error_code")
pub fn web_error_code() -> Int32 {
  error_ref.val
}

///|
fn set_output_json(j : @json.Json) -> Unit {
  output_ref.val = @utf8.encode(j.stringify())
}

// ---------------------------------------------------------------------------
// Request parsing helpers (flat object; no nesting beyond string arrays).
// ---------------------------------------------------------------------------

///|
fn skip_ws(s : String, start : Int32) -> Int32 {
  let n = s.length()
  let mut i = start
  while i < n {
    match s.get_char(i) {
      Some(c) =>
        if c == ' ' || c == '\n' || c == '\r' || c == '\t' {
          i = i + 1
        } else {
          break
        }
      None => break
    }
  }
  i
}

///|
// Reads one JSON string literal starting at the opening quote.

///|
/// Returns (decoded text, index just past the closing quote).
fn read_string(s : String, start : Int32) -> (String, Int32) {
  let out : StringBuilder = StringBuilder()
  let n = s.length()
  let mut i = start + 1
  while i < n {
    match s.get_char(i) {
      None => break
      Some('"') => return (out.to_string(), i + 1)
      Some('\\') =>
        if i + 1 >= n {
          i = n
        } else {
          match s.get_char(i + 1) {
            Some('n') => out.write_char('\n')
            Some('t') => out.write_char('\t')
            Some('r') => out.write_char('\r')
            Some(e) => out.write_char(e)
            None => ()
          }
          i = i + 2
        }
      Some(c) => {
        out.write_char(c)
        i = i + 1
      }
    }
  }
  (out.to_string(), i)
}

///|
fn read_int(s : String, start : Int32) -> (Int32, Int32) {
  let n = s.length()
  let mut i = skip_ws(s, start)
  let mut negative = false
  if i < n && s.get_char(i) is Some('-') {
    negative = true
    i = i + 1
  }
  let mut value = 0
  let mut digits = 0
  while i < n {
    match s.get_char(i) {
      Some(c) => {
        let d = c.to_int() - '0'.to_int()
        if d < 0 || d > 9 {
          break
        }
        value = value * 10 + d
        digits = digits + 1
        i = i + 1
      }
      None => break
    }
  }
  if digits == 0 {
    return (0, start)
  }
  (if negative { -value } else { value }, i)
}

///|
priv struct ParsedRequest {
  ints : Map[String, Int32]
  strings : Map[String, String]
  lists : Map[String, Array[String]]
}

///|
fn empty_request() -> ParsedRequest {
  { ints: Map([]), strings: Map([]), lists: Map([]), }
}

///|
fn parse_request(body : String) -> ParsedRequest {
  let req = empty_request()
  let n = body.length()
  let mut i = 0
  while i < n {
    i = skip_ws(body, i)
    if i >= n {
      break
    }
    if body.get_char(i) is Some('{') {
      i = i + 1
      continue
    }
    if body.get_char(i) is Some(',') {
      i = i + 1
      continue
    }
    if body.get_char(i) != Some('"') {
      i = i + 1
      continue
    }
    let (key, after_key) = read_string(body, i)
    i = skip_ws(body, after_key)
    if i >= n || body.get_char(i) != Some(':') {
      i = after_key
      continue
    }
    i = skip_ws(body, i + 1)
    if i >= n {
      break
    }
    let c = body.get_char(i)
    if c is Some('"') {
      let (text, next) = read_string(body, i)
      req.strings[key] = text
      i = next
    } else if c is Some('[') {
      let values : Array[String] = []
      let mut j = skip_ws(body, i + 1)
      while j < n {
        match body.get_char(j) {
          Some(']') => {
            j = j + 1
            break
          }
          Some(',') => j = skip_ws(body, j + 1)
          Some('"') => {
            let (text, next) = read_string(body, j)
            values.push(text)
            j = next
          }
          _ => j = j + 1
        }
      }
      req.lists[key] = values
      i = j
    } else {
      let (value, next) = read_int(body, i)
      req.ints[key] = value
      i = if next > i { next } else { i + 1 }
    }
  }
  req
}

///|
fn request_string(req : ParsedRequest, key : String) -> String {
  req.strings.get_or_default(key, "")
}

///|
fn request_list(req : ParsedRequest, key : String) -> Array[String] {
  req.lists.get_or_default(key, [])
}

///|
fn request_int(req : ParsedRequest, key : String, fallback : Int32) -> Int32 {
  req.ints.get_or_default(key, fallback)
}

// ---------------------------------------------------------------------------
// JSON encoding
// ---------------------------------------------------------------------------

///|
fn cols_json(cols : Array[String]) -> @json.Json {
  @json.Json::array(cols.map(fn(c) { @json.Json::string(c) }))
}

///|
fn string_or_null(value : String?) -> @json.Json {
  match value {
    Some(text) => @json.Json::string(text)
    None => @json.Json::null()
  }
}

///|
fn outcome_json(outcome : @datakit.KReleaseOutcome) -> @json.Json {
  let fields : Map[String, @json.Json] = Map([])
  fields["ok"] = @json.Json::boolean(outcome.is_released())
  fields["report"] = @json.Json::string(outcome.report())
  fields["csv"] = string_or_null(outcome.csv())
  fields["input_rows"] = @json.Json::number(outcome.input_rows().to_double())
  fields["released_rows"] = @json.Json::number(
    outcome.released_rows().to_double(),
  )
  fields["suppressed_rows"] = @json.Json::number(
    outcome.suppressed_rows().to_double(),
  )
  fields["small_groups"] = @json.Json::number(
    outcome.small_groups().to_double(),
  )
  fields["min_released_group"] = @json.Json::number(
    outcome.min_released_group().to_double(),
  )
  fields["reason"] = @json.Json::string(outcome.reason())
  @json.Json::object(fields)
}

///|
fn diversity_json(outcome : @datakit.LDiversityOutcome) -> @json.Json {
  let fields : Map[String, @json.Json] = Map([])
  fields["ok"] = @json.Json::boolean(outcome.is_released())
  fields["report"] = @json.Json::string(outcome.report())
  fields["csv"] = string_or_null(outcome.csv())
  fields["input_rows"] = @json.Json::number(outcome.input_rows().to_double())
  fields["released_rows"] = @json.Json::number(
    outcome.released_rows().to_double(),
  )
  fields["suppressed_rows"] = @json.Json::number(
    outcome.suppressed_rows().to_double(),
  )
  fields["small_groups"] = @json.Json::number(
    outcome.small_groups().to_double(),
  )
  fields["non_diverse_groups"] = @json.Json::number(
    outcome.non_diverse_groups().to_double(),
  )
  fields["min_released_group"] = @json.Json::number(
    outcome.min_released_group().to_double(),
  )
  fields["min_released_diversity"] = @json.Json::number(
    outcome.min_released_diversity().to_double(),
  )
  fields["reason"] = @json.Json::string(outcome.reason())
  @json.Json::object(fields)
}

///|
fn audit_json(audit : @datakit.CompositionAudit) -> @json.Json {
  let fields : Map[String, @json.Json] = Map([])
  fields["status"] = @json.Json::string(audit.status())
  fields["report"] = @json.Json::string(audit.report())
  fields["subjects"] = @json.Json::number(audit.subjects.to_double())
  fields["individually_below_k"] = @json.Json::number(
    audit.individually_below_k().to_double(),
  )
  fields["intersection_below_k"] = @json.Json::number(
    audit.intersection_below_k().to_double(),
  )
  fields["minimum_intersection"] = @json.Json::number(
    audit.minimum_intersection().to_double(),
  )
  @json.Json::object(fields)
}

///|
// Per-subject view for the interactive page: the size of each subject's
// equivalence class in the left release, in the right release, and in their
// intersection. Counts only; computed from the public LinkageSnapshot fields
// and aligned exactly the way audit_composition aligns them.
fn composition_details_json(
  left : @datakit.LinkageSnapshot,
  right : @datakit.LinkageSnapshot,
) -> @json.Json {
  let right_index : Map[String, Int32] = Map([])
  let right_sizes : Map[String, Int32] = Map([])
  for j in 0..<right.subject_ids.length() {
    right_index[right.subject_ids[j]] = j
    let key = right.group_keys[j]
    right_sizes[key] = right_sizes.get_or_default(key, 0) + 1
  }
  let left_sizes : Map[String, Int32] = Map([])
  for i in 0..<left.subject_ids.length() {
    let key = left.group_keys[i]
    left_sizes[key] = left_sizes.get_or_default(key, 0) + 1
  }
  let pair_sizes : Map[String, Int32] = Map([])
  for i in 0..<left.subject_ids.length() {
    let j = right_index.get(left.subject_ids[i]).unwrap()
    let pair = left.group_keys[i] + "\u{1F}" + right.group_keys[j]
    pair_sizes[pair] = pair_sizes.get_or_default(pair, 0) + 1
  }
  let rows : Array[@json.Json] = []
  for i in 0..<left.subject_ids.length() {
    let j = right_index.get(left.subject_ids[i]).unwrap()
    let left_key = left.group_keys[i]
    let right_key = right.group_keys[j]
    let pair = left_key + "\u{1F}" + right_key
    let entry : Map[String, @json.Json] = Map([])
    entry["subject"] = @json.Json::string(left.subject_ids[i])
    entry["left_group"] = @json.Json::string(left_key)
    entry["right_group"] = @json.Json::string(right_key)
    entry["left_size"] = @json.Json::number(
      left_sizes.get_or_default(left_key, 0).to_double(),
    )
    entry["right_size"] = @json.Json::number(
      right_sizes.get_or_default(right_key, 0).to_double(),
    )
    entry["intersection_size"] = @json.Json::number(
      pair_sizes.get_or_default(pair, 0).to_double(),
    )
    rows.push(@json.Json::object(entry))
  }
  @json.Json::array(rows)
}

///|
fn table_json(table : @datakit.CsvTable) -> @json.Json {
  let fields : Map[String, @json.Json] = Map([])
  fields["headers"] = cols_json(table.headers())
  fields["row_count"] = @json.Json::number(table.row_count().to_double())
  let rows = @json.Json::array(table.rows().map(fn(row) { cols_json(row) }))
  fields["rows"] = rows
  @json.Json::object(fields)
}

// ---------------------------------------------------------------------------
// Exported entry points
// ---------------------------------------------------------------------------

///|
// k-anonymity release: runs the caller's plan twice — once with the requested

///|
/// suppression budget and once with budget 0 — so the page can show both the
/// blocked and the released outcome for the same table.
#export_name("web_run_kanon")
pub fn web_run_kanon() -> Int32 {
  error_ref.val = 0
  let req = parse_request(request_buf.to_string())
  let table = @datakit.parse_csv(request_string(req, "csv"))
  let quasi = request_list(req, "quasi")
  let output = request_list(req, "output")
  let k = request_int(req, "k", 2)
  let budget = request_int(req, "max_suppressed", 0)
  let released = @datakit.KReleasePlan::new(quasi, output, k, budget).release(
    table,
  )
  let blocked = @datakit.KReleasePlan::new(quasi, output, k, 0).release(table)
  let fields : Map[String, @json.Json] = Map([])
  fields["status"] = @json.Json::string("ok")
  fields["quasi"] = cols_json(quasi)
  fields["output"] = cols_json(output)
  fields["k"] = @json.Json::number(k.to_double())
  fields["max_suppressed"] = @json.Json::number(budget.to_double())
  fields["table"] = table_json(table)
  fields["released"] = outcome_json(released)
  fields["blocked"] = outcome_json(blocked)
  set_output_json(@json.Json::object(fields))
  0
}

///|
// l-diversity comparison: distinct l (l=2, budget 8), entropy l (l=2, budget 4
// and budget 0). Mirrors examples/entropy_diversity exactly.
#export_name("web_run_diversity")
pub fn web_run_diversity() -> Int32 {
  error_ref.val = 0
  let req = parse_request(request_buf.to_string())
  let table = @datakit.parse_csv(request_string(req, "csv"))
  let quasi = request_list(req, "quasi")
  let output = request_list(req, "output")
  let sensitive = request_string(req, "sensitive")
  let k = request_int(req, "k", 2)
  let l = request_int(req, "l", 2)
  let distinct_budget = request_int(req, "distinct_budget", 8)
  let entropy_budget = request_int(req, "entropy_budget", 4)
  let strict_budget = request_int(req, "strict_budget", 0)
  let distinct = @datakit.LDiversityPlan::new(
    quasi, output, sensitive, k, l, distinct_budget,
  ).release(table)
  let entropy = @datakit.EntropyLDiversityPlan::new(
    quasi, output, sensitive, k, l, entropy_budget,
  ).release(table)
  let entropy_strict = @datakit.EntropyLDiversityPlan::new(
    quasi, output, sensitive, k, l, strict_budget,
  ).release(table)
  let fields : Map[String, @json.Json] = Map([])
  fields["status"] = @json.Json::string("ok")
  fields["table"] = table_json(table)
  fields["k"] = @json.Json::number(k.to_double())
  fields["l"] = @json.Json::number(l.to_double())
  fields["distinct_budget"] = @json.Json::number(distinct_budget.to_double())
  fields["entropy_budget"] = @json.Json::number(entropy_budget.to_double())
  fields["strict_budget"] = @json.Json::number(strict_budget.to_double())
  fields["distinct"] = diversity_json(distinct)
  fields["entropy"] = diversity_json(entropy)
  fields["entropy_strict"] = diversity_json(entropy_strict)
  set_output_json(@json.Json::object(fields))
  0
}

///|
// Two-release linkage audit on the same population. Left and right snapshots
// each carry their own quasi-identifier columns; "id" is the local stable
// subject label and is never an output column.
#export_name("web_run_composition")
pub fn web_run_composition() -> Int32 {
  error_ref.val = 0
  let req = parse_request(request_buf.to_string())
  let left_csv = request_string(req, "left_csv")
  let right_csv = request_string(req, "right_csv")
  let left = @datakit.linkage_snapshot(
    @datakit.parse_csv(left_csv),
    "id",
    request_list(req, "left_quasi"),
  )
  let right = @datakit.linkage_snapshot(
    @datakit.parse_csv(right_csv),
    "id",
    request_list(req, "right_quasi"),
  )
  let k = request_int(req, "k", 2)
  let fields : Map[String, @json.Json] = Map([])
  fields["status"] = @json.Json::string("ok")
  fields["left_table"] = table_json(@datakit.parse_csv(left_csv))
  fields["right_table"] = table_json(@datakit.parse_csv(right_csv))
  match (left, right) {
    (Some(a), Some(b)) => {
      let audit = @datakit.audit_composition(a, b, k)
      fields["left_valid"] = @json.Json::boolean(true)
      fields["right_valid"] = @json.Json::boolean(true)
      fields["audit"] = audit_json(audit)
      fields["details"] = composition_details_json(a, b)
    }
    _ => {
      fields["left_valid"] = @json.Json::boolean(left is Some(_))
      fields["right_valid"] = @json.Json::boolean(right is Some(_))
      fields["audit"] = @json.Json::null()
      fields["message"] = @json.Json::string(
        "linkage_snapshot rejected one side: needs one row per distinct non-blank id, no blank quasi value, consistent columns",
      )
    }
  }
  set_output_json(@json.Json::object(fields))
  0
}

///|
// Self-test hook used by the build script: runs the canonical entropy example
// and returns one line the script can compare with the CLI output.
#export_name("web_selftest")
pub fn web_selftest() -> Int32 {
  let table = @datakit.parse_csv(
    "age,disease\n20,flu\n20,flu\n20,cold\n20,cold\n30,flu\n30,flu\n30,flu\n30,cold",
  )
  let out = @datakit.EntropyLDiversityPlan::new(
    ["age"],
    ["age", "disease"],
    "disease",
    2,
    2,
    4,
  ).release(table)
  output_ref.val = @utf8.encode(out.report())
  0
}
