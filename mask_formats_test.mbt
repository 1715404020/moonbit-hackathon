// Tests for ID-card region and strong validation.

///|
test "region check rejects provinces that do not exist" {
  assert_eq(@moonbit-hackathon.is_cn_id_card_region("11010519491231002X"), true) // 11 北京
  assert_eq(@moonbit-hackathon.is_cn_id_card_region("440305199003079999"), true) // 44 广东（形状成立即可）
  assert_eq(
    @moonbit-hackathon.is_cn_id_card_region("99010519491231002X"),
    false,
  ) // 99 不存在
  assert_eq(
    @moonbit-hackathon.is_cn_id_card_region("00010519491231002X"),
    false,
  ) // 00 不存在
  assert_eq(
    @moonbit-hackathon.is_cn_id_card_region("91010519491231002X"),
    false,
  ) // 91 不存在
}

///|
test "region check requires a well-shaped number" {
  assert_eq(@moonbit-hackathon.is_cn_id_card_region("11010519491231002"), false) // 17 chars
  assert_eq(@moonbit-hackathon.is_cn_id_card_region("abc"), false)
}

///|
test "strong id card validation combines checksum and region" {
  // Textbook GB 11643-1999 example, valid checksum (X), region 11 (北京).
  assert_eq(@moonbit-hackathon.is_cn_id_card_strong("11010519491231002X"), true)
  // Same shape, wrong check digit.
  assert_eq(
    @moonbit-hackathon.is_cn_id_card_strong("110105194912310021"),
    false,
  )
  // Valid checksum shape but nonexistent region.
  assert_eq(
    @moonbit-hackathon.is_cn_id_card_strong("99010519491231002X"),
    false,
  )
}

///|
test "region check alone does not imply checksum validity" {
  assert_eq(@moonbit-hackathon.is_cn_id_card_region("110105194912310021"), true)
  assert_eq(
    @moonbit-hackathon.is_cn_id_card_checksum("110105194912310021"),
    false,
  )
}
