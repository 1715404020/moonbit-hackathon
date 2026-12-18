// Basic statistics over numeric samples.

///|
/// Return a copy of the values sorted ascending (insertion sort; inputs are small).
fn sorted_values(values : Array[Double]) -> Array[Double] {
  let out : Array[Double] = []
  for v in values {
    out.push(v)
  }
  let n = out.length()
  for i in 1..<n {
    let key = out[i]
    let mut j = i - 1
    let mut going = true
    while j >= 0 && going {
      if out[j] > key {
        out[j + 1] = out[j]
        j = j - 1
      } else {
        going = false
      }
    }
    out[j + 1] = key
  }
  out
}

///|
/// Arithmetic mean, or None for an empty input.
pub fn stats_mean(values : Array[Double]) -> Double? {
  let n = values.length()
  if n == 0 {
    return None
  }
  let mut sum = 0.0
  for v in values {
    sum = sum + v
  }
  Some(sum / n.to_double())
}

///|
/// Median, or None for an empty input.
pub fn stats_median(values : Array[Double]) -> Double? {
  let n = values.length()
  if n == 0 {
    return None
  }
  let s = sorted_values(values)
  if n % 2 == 1 {
    return Some(s[n / 2])
  }
  Some((s[n / 2 - 1] + s[n / 2]) / 2.0)
}

///|
/// Quantile by linear interpolation; `q` is clamped to [0, 1].
pub fn stats_quantile(values : Array[Double], q : Double) -> Double? {
  let n = values.length()
  if n == 0 {
    return None
  }
  let s = sorted_values(values)
  if n == 1 {
    return Some(s[0])
  }
  let clamped = if q < 0.0 { 0.0 } else if q > 1.0 { 1.0 } else { q }
  let pos = clamped * (n - 1).to_double()
  let lo = pos.to_int()
  if lo >= n - 1 {
    return Some(s[n - 1])
  }
  let frac = pos - lo.to_double()
  Some(s[lo] + (s[lo + 1] - s[lo]) * frac)
}

///|
/// Smallest value, or None for an empty input.
pub fn stats_min(values : Array[Double]) -> Double? {
  let n = values.length()
  if n == 0 {
    return None
  }
  let mut m = values[0]
  for v in values {
    if v < m {
      m = v
    }
  }
  Some(m)
}

///|
/// Largest value, or None for an empty input.
pub fn stats_max(values : Array[Double]) -> Double? {
  let n = values.length()
  if n == 0 {
    return None
  }
  let mut m = values[0]
  for v in values {
    if v > m {
      m = v
    }
  }
  Some(m)
}

///|
/// Population standard deviation, or None for an empty input.
pub fn stats_std_dev(values : Array[Double]) -> Double? {
  match stats_mean(values) {
    None => None
    Some(mean) => {
      let mut acc = 0.0
      for v in values {
        let d = v - mean
        acc = acc + d * d
      }
      Some((acc / values.length().to_double()).sqrt())
    }
  }
}

///|
/// Sum of all values (0.0 for an empty input).
pub fn stats_sum(values : Array[Double]) -> Double {
  let mut acc = 0.0
  for v in values {
    acc = acc + v
  }
  acc
}

///|
/// Parse a simple decimal number (optional sign, digits, optional fraction).
/// Returns None for malformed input. Kept self-contained to avoid dependencies.
fn parse_decimal(s : String) -> Double? {
  let t = text_trim(s)
  let chars = t.to_array()
  let n = chars.length()
  if n == 0 {
    return None
  }
  let mut i = 0
  let mut negative = false
  if chars[0] == '-' {
    negative = true
    i = 1
  } else if chars[0] == '+' {
    i = 1
  }
  if i >= n {
    return None
  }
  let mut whole = 0.0
  let mut digits = 0
  while i < n && chars[i] >= '0' && chars[i] <= '9' {
    whole = whole * 10.0 + (chars[i].to_int() - '0'.to_int()).to_double()
    digits = digits + 1
    i = i + 1
  }
  if digits == 0 {
    return None
  }
  let mut fraction = 0.0
  if i < n && chars[i] == '.' {
    i = i + 1
    let mut scale = 0.1
    while i < n && chars[i] >= '0' && chars[i] <= '9' {
      fraction = fraction +
        (chars[i].to_int() - '0'.to_int()).to_double() * scale
      scale = scale / 10.0
      i = i + 1
    }
  }
  if i != n {
    return None
  }
  let value = whole + fraction
  if negative {
    Some(-value)
  } else {
    Some(value)
  }
}

///|
/// Convert a numeric CSV column into doubles, skipping unparseable cells.
pub fn column_to_doubles(
  table : CsvTable,
  column_name : String,
) -> Array[Double] {
  let out : Array[Double] = []
  let header = table.headers()
  match header.search(column_name) {
    None => out
    Some(j) => {
      for row in table.rows() {
        if j < row.length() {
          match parse_decimal(row[j]) {
            Some(v) => out.push(v)
            None => ()
          }
        }
      }
      out
    }
  }
}
