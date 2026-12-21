// An end-to-end demonstration of the pipeline.
//
// The report is produced by `demo_masking_report()` in the library package so a
// test can pin its content; `examples/masking` is a thin main that prints it:
//
//     moon run examples/masking

///|
/// A small messy CSV: one repeated phone number, one placeholder that is not a
/// phone number, one ID number with a wrong check code, and one ragged row.
fn demo_sample_csv() -> String {
  let mut s = "姓名,手机号,身份证号\n"
  s = s + "郭隆隆,13812345678,11010519491231002X\n"
  s = s + "李四,13900001111,123456199001011233\n"
  s = s + "王五,n/a,123456199001011234\n"
  s = s + "赵六,13812345678"
  s
}

///|
/// Render the whole demonstration: structure problems, strict masking with its
/// audit trail, reversible tokenization, and the restore step.
pub fn demo_masking_report() -> String {
  let table = parse_csv(demo_sample_csv())

  let mut out = "# 1. 原始数据\n\n"
  out = out + serialize_csv(table) + "\n"

  out = out + "# 2. 结构校验\n\n"
  let schema = Schema::new([
    Column::new("姓名", col_required()),
    Column::new("手机号", col_required()),
  ])
  let problems = schema.validate(table)
  out = out + "问题数：" + text_int(problems.length()) + "\n\n"
  for p in problems {
    let line = "- 第 " +
      text_int(p.row()) +
      " 行，列「" +
      p.column() +
      "」：" +
      p.message() +
      "\n"
    out = out + line
  }

  out = out + "\n# 3. 严格脱敏（格式不符则保持原值）\n\n"
  let policy = MaskPolicy::new([
    MaskRule::new("手机号", "mobile", fn(s) { is_cn_mobile(s) }, fn(s) {
      mask_phone(s)
    }),
    MaskRule::new(
      "身份证号",
      "id-card",
      fn(s) { is_cn_id_card_checksum(s) },
      fn(s) { mask_id_card(s) },
    ),
  ]).with_strict()
  let outcome = policy.apply(table)
  out = out + serialize_csv(outcome.table()) + "\n"
  out = out + outcome.report_markdown() + "\n"
  let clean = if outcome.is_clean() { "是" } else { "否" }
  out = out + "全部合规：" + clean + "\n"

  out = out + "\n# 4. 令牌化（可逆，同值同令牌）\n\n"
  let tokens = TokenMap::from_column("PHONE", table, "手机号")
  match tokens.apply(table, "手机号") {
    Some(tokenized) => {
      out = out + serialize_csv(tokenized) + "\n"
      out = out + tokens.report_markdown() + "\n"
      out = out + "# 5. 还原\n\n"
      out = out + serialize_csv(tokens.restore(tokenized, "手机号")) + "\n"
    }
    None =>
      out = out + "令牌化失败：目标列重复或值与令牌冲突。\n"
  }
  out
}
