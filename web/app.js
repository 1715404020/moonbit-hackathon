/* MBT DataKit browser demo.
 *
 * All privacy computation happens in webdemo.wasm, a wasm-gc module compiled
 * from MoonBit. This file only:
 *   - loads and instantiates the module (0 host imports),
 *   - marshals the form inputs into a small JSON request,
 *   - renders the JSON response as cards and tables.
 *
 * There is no privacy logic and no dataset here: every number and CSV shown
 * comes back from the module, which calls the same public library functions
 * as examples/privacy_release and examples/entropy_diversity.
 */
(() => {
  "use strict";

  const $ = (sel, root = document) => root.querySelector(sel);
  const $$ = (sel, root = document) => Array.from(root.querySelectorAll(sel));

  // ---------------------------------------------------------------- wasm ----
  const WASM_CANDIDATES = [
    "./webdemo.wasm",
    "../_build/wasm-gc/release/build/webdemo/webdemo.wasm",
  ];

  let bridge = null;

  class Bridge {
    constructor(instance, byteLength, exportNames) {
      this.ex = instance.exports;
      this.byteLength = byteLength;
      this.exportNames = exportNames;
    }

    call(name, request) {
      const ex = this.ex;
      ex.web_reset();
      for (const ch of request) ex.web_push(ch.codePointAt(0));
      const rc = ex[name]();
      if (rc !== 0) throw new Error(`${name}() returned ${rc}`);
      const len = ex.web_out_len();
      const buf = new Uint8Array(len);
      for (let i = 0; i < len; i++) buf[i] = ex.web_out_byte(i);
      const text = new TextDecoder().decode(buf);
      return JSON.parse(text);
    }
  }

  async function loadWasm() {
    const gate = $("#gate");
    const gateIco = $("#gate-ico");
    const gateText = $("#gate-text");
    const chipDot = $("#chip-dot");
    const chipWasm = $("#chip-wasm");
    let lastErr = "";

    for (const url of WASM_CANDIDATES) {
      try {
        const res = await fetch(url, { cache: "no-store" });
        if (!res.ok) {
          lastErr = `${url}: HTTP ${res.status}`;
          continue;
        }
        const bytes = await res.arrayBuffer();
        const mod = new WebAssembly.Module(bytes);
        const imports = WebAssembly.Module.imports(mod);
        if (imports.length !== 0) {
          lastErr = `${url}: module has ${imports.length} import(s)`;
          continue;
        }
        const instance = await WebAssembly.instantiate(mod, {});
        const exportNames = WebAssembly.Module.exports(mod).map((e) => e.name);
        bridge = new Bridge(instance, bytes.byteLength, exportNames);

        gate.className = "gate ok";
        gateIco.textContent = "✓";
        gateText.innerHTML =
          `wasm-gc 模块已加载：<code>${escapeHtml(url.split("/").pop())}</code>，` +
          `<b>${bytes.byteLength.toLocaleString("en-US")}</b> 字节，` +
          `<b>0</b> 个宿主导入，<b>${exportNames.length}</b> 个导出函数。下面的结果全部由它实时算出。`;
        chipDot.className = "dot ok";
        chipWasm.innerHTML = `wasm 已就绪 · <b>${(bytes.byteLength / 1024).toFixed(1)} KB</b>`;
        return true;
      } catch (err) {
        lastErr = `${url}: ${err && err.message ? err.message : err}`;
      }
    }

    gate.className = "gate bad";
    gateIco.textContent = "✗";
    gateText.innerHTML =
      `加载 <code>webdemo.wasm</code> 失败（${escapeHtml(lastErr)}）。` +
      ` 可在仓库根运行 <code>node scripts/build-web.mjs</code> 生成产物，` +
      ` 并用任意静态服务器打开 <code>web/</code>；本页本身不依赖网络。`;
    chipDot.className = "dot bad";
    chipWasm.textContent = "wasm 未加载";
    for (const btn of $$(".btn")) btn.disabled = true;
    return false;
  }

  // ------------------------------------------------------------- helpers ----
  function escapeHtml(value) {
    return String(value)
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;")
      .replaceAll("'", "&#39;");
  }

  const REASON_TEXT = {
    released: "预算之内，输出 CSV。",
    suppression_budget_exceeded: "需要抑制的行数超过 max_suppressed，整次发布被拒绝，不输出任何 CSV。",
    no_rows_remaining: "所有行都被抑制，没有可放行的数据。",
    invalid_plan: "计划非法：k < 2、预算为负、列清单为空，或多样性的敏感列为空。",
    duplicate_plan_column: "计划里的列名有重复。",
    empty_header: "CSV 表头为空，或存在空白列名。",
    duplicate_header: "CSV 表头里有重复列名。",
    missing_quasi_column: "quasi 列不在 CSV 表头里。",
    quasi_column_not_exported: "quasi 列没有同时出现在 output 列里（防止只按准标识符分组却不输出它）。",
    missing_output_column: "output 列不在 CSV 表头里。",
    missing_sensitive_column: "sensitive 列不在 CSV 表头里。",
    blank_quasi_value: "某个 quasi 单元格是空白。",
    blank_sensitive_value: "某个 sensitive 单元格是空白。",
    empty_dataset: "没有数据行。",
    ragged_row: "某一行的列数和表头不一致。",
    allowed: "交集里的每一组都 ≥ k。",
    intersection_below_k: "交集里出现了 < k 的组：单个发布安全，合起来就未必。",
    invalid_k: "k < 2，无法进行组合审计。",
    population_mismatch: "两次发布的被审计人口或 ID 不一致（或某张表无法构建快照）。",
  };

  function reasonText(code) {
    return REASON_TEXT[code] || "（未知 reason 码）";
  }

  function badge(code, tone) {
    return `<span class="badge ${tone}" title="${escapeHtml(reasonText(code))}">${escapeHtml(code)}</span>`;
  }

  function tile(label, value, dim) {
    const v = value === null || value === undefined ? "—" : String(value);
    return `<div class="tile"><span class="k">${escapeHtml(label)}</span><span class="v${dim ? " dim" : ""}">${escapeHtml(v)}</span></div>`;
  }

  function csvBlock(csv, label) {
    if (csv === null || csv === undefined) return "";
    const norm = String(csv).replaceAll("\r\n", "\n").replaceAll("\r", "\n");
    const lines = norm.split("\n");
    const header = lines.shift() ?? "";
    const body = lines.join("\n");
    return (
      `<div class="csv-block"><h4>${escapeHtml(label || "输出 CSV")}</h4>` +
      `<pre class="csv"><span class="hdr">${escapeHtml(header)}</span>` +
      (body ? "\n" + escapeHtml(body) : "") +
      `</pre></div>`
    );
  }

  function parsedTable(table, label) {
    if (!table) return "";
    const head = table.headers
      .map((h) => `<th class="mono">${escapeHtml(h)}</th>`)
      .join("");
    const rows = table.rows
      .map(
        (row, i) =>
          `<tr><td class="mono" style="color:#94a3b8">${i + 1}</td>` +
          row.map((cell) => `<td class="mono">${escapeHtml(cell)}</td>`).join("") +
          `</tr>`,
      )
      .join("");
    return (
      `<details class="parsed"><summary>查看解析后的输入表 · ${table.row_count} 行 × ${table.headers.length} 列</summary>` +
      `<div class="tbl-wrap"><table><thead><tr><th>#</th>${head}</tr></thead><tbody>${rows}</tbody></table></div></details>`
    );
  }

  function firstLineHeaders(csv) {
    // The demo's own CSV textarea: take the first line, honouring double quotes.
    const line = String(csv).split(/\r?\n/, 1)[0] ?? "";
    const out = [];
    let cur = "";
    let inQuotes = false;
    for (let i = 0; i < line.length; i++) {
      const c = line[i];
      if (inQuotes) {
        if (c === '"') {
          if (line[i + 1] === '"') {
            cur += '"';
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          cur += c;
        }
      } else if (c === '"') {
        inQuotes = true;
      } else if (c === ",") {
        out.push(cur.trim());
        cur = "";
      } else {
        cur += c;
      }
    }
    out.push(cur.trim());
    return out.filter((h) => h.length > 0);
  }

  // -------------------------------------------------------------- presets ----
  const K_EXAMPLE_CSV =
    "age,area,internal_note\n20,N,private-A\n20,N,private-B\n30,S,private-C";

  const PRESETS = {
    "kanon-example": {
      tab: "kanon",
      csv: K_EXAMPLE_CSV,
      quasi: ["age", "area"],
      output: ["age", "area"],
      k: "2",
      max: "1",
    },
    "kanon-budget0": {
      tab: "kanon",
      csv: K_EXAMPLE_CSV,
      quasi: ["age", "area"],
      output: ["age", "area"],
      k: "2",
      max: "0",
    },
    "kanon-all-ok": {
      tab: "kanon",
      csv: "age,area,note\n20,N,a\n20,N,b\n30,S,c\n30,S,d",
      quasi: ["age", "area"],
      output: ["age", "area"],
      k: "2",
      max: "2",
    },
    "kanon-none": {
      tab: "kanon",
      csv: "age,area\n20,N\n20,S\n30,N\n30,S",
      quasi: ["age", "area"],
      output: ["age", "area"],
      k: "2",
      max: "4",
    },
    "kanon-k1": {
      tab: "kanon",
      csv: K_EXAMPLE_CSV,
      quasi: ["age", "area"],
      output: ["age", "area"],
      k: "1",
      max: "1",
    },

    "composition-example": {
      tab: "composition",
      leftCsv: "id,age\nu1,20\nu2,20\nu3,30\nu4,30",
      rightCsv: "id,area\nu4,S\nu2,S\nu1,N\nu3,N",
      leftQuasi: ["age"],
      rightQuasi: ["area"],
      k: "2",
    },
    "composition-safe": {
      tab: "composition",
      leftCsv: "id,age\nu1,20\nu2,20\nu3,30\nu4,30",
      rightCsv: "id,area\nu1,N\nu2,N\nu3,S\nu4,S",
      leftQuasi: ["age"],
      rightQuasi: ["area"],
      k: "2",
    },
    "composition-mismatch": {
      tab: "composition",
      leftCsv: "id,age\nu1,20\nu2,20\nu3,30\nu4,30",
      rightCsv: "id,area\nu1,N\nu2,N\nu3,S",
      leftQuasi: ["age"],
      rightQuasi: ["area"],
      k: "2",
    },
    "composition-k1": {
      tab: "composition",
      leftCsv: "id,age\nu1,20\nu2,20\nu3,30\nu4,30",
      rightCsv: "id,area\nu4,S\nu2,S\nu1,N\nu3,N",
      leftQuasi: ["age"],
      rightQuasi: ["area"],
      k: "1",
    },
    "composition-dupid": {
      tab: "composition",
      leftCsv: "id,age\nu1,20\nu2,20\nu3,30\nu4,30",
      rightCsv: "id,area\nu4,S\nu2,S\nu1,N\nu1,N",
      leftQuasi: ["age"],
      rightQuasi: ["area"],
      k: "2",
    },

    "diversity-example": {
      tab: "diversity",
      csv: "age,disease\n20,flu\n20,flu\n20,cold\n20,cold\n30,flu\n30,flu\n30,flu\n30,cold",
      quasi: ["age"],
      output: ["age", "disease"],
      sensitive: "disease",
      k: "2",
      l: "2",
    },
    "diversity-homogeneous": {
      tab: "diversity",
      csv: "age,disease\n20,flu\n20,flu\n20,flu\n20,flu",
      quasi: ["age"],
      output: ["age", "disease"],
      sensitive: "disease",
      k: "2",
      l: "2",
    },
  };

  // In-memory selection model: survives CSV edits as long as the column stays.
  const model = {
    kanon: { quasi: new Set(), output: new Set() },
    composition: { leftQuasi: new Set(), rightQuasi: new Set() },
    diversity: { quasi: new Set(), output: new Set(), sensitive: "" },
  };

  function pickerHtml(role, headers, selectedSet) {
    return headers
      .map((h) => {
        const checked = selectedSet.has(h) ? " checked" : "";
        return (
          `<label class="pick"><input type="checkbox" data-role="${role}" value="${escapeHtml(h)}"${checked}>` +
          `<span>${escapeHtml(h)}</span></label>`
        );
      })
      .join("");
  }

  function readChecked(container) {
    return $$('input[type="checkbox"]:checked', container).map((el) => el.value);
  }

  function syncKanonPickers(seed) {
    const headers = firstLineHeaders($("#kanon-csv").value);
    if (seed) {
      model.kanon.quasi = new Set(seed.quasi);
      model.kanon.output = new Set(seed.output);
    } else {
      model.kanon.quasi = new Set([...model.kanon.quasi].filter((h) => headers.includes(h)));
      model.kanon.output = new Set([...model.kanon.output].filter((h) => headers.includes(h)));
    }
    if (model.kanon.quasi.size === 0 && headers.length > 0) model.kanon.quasi.add(headers[0]);
    if (model.kanon.output.size === 0) model.kanon.output = new Set(headers);
    $("#kanon-quasi").innerHTML = pickerHtml("quasi", headers, model.kanon.quasi);
    $("#kanon-output").innerHTML = pickerHtml("output", headers, model.kanon.output);
  }

  function syncCompositionPickers(seed) {
    const leftHeaders = firstLineHeaders($("#composition-left-csv").value);
    const rightHeaders = firstLineHeaders($("#composition-right-csv").value);
    const leftCandidates = leftHeaders.filter((h) => h !== "id");
    const rightCandidates = rightHeaders.filter((h) => h !== "id");
    if (seed) {
      model.composition.leftQuasi = new Set(seed.leftQuasi);
      model.composition.rightQuasi = new Set(seed.rightQuasi);
    } else {
      model.composition.leftQuasi = new Set([...model.composition.leftQuasi].filter((h) => leftCandidates.includes(h)));
      model.composition.rightQuasi = new Set([...model.composition.rightQuasi].filter((h) => rightCandidates.includes(h)));
    }
    if (model.composition.leftQuasi.size === 0) model.composition.leftQuasi = new Set(leftCandidates);
    if (model.composition.rightQuasi.size === 0) model.composition.rightQuasi = new Set(rightCandidates);
    $("#composition-left-quasi").innerHTML = pickerHtml("leftQuasi", leftCandidates, model.composition.leftQuasi);
    $("#composition-right-quasi").innerHTML = pickerHtml("rightQuasi", rightCandidates, model.composition.rightQuasi);
  }

  function syncDiversityPickers(seed) {
    const headers = firstLineHeaders($("#diversity-csv").value);
    if (seed) {
      model.diversity.quasi = new Set(seed.quasi);
      model.diversity.output = new Set(seed.output);
      model.diversity.sensitive = seed.sensitive || "";
    } else {
      model.diversity.quasi = new Set([...model.diversity.quasi].filter((h) => headers.includes(h)));
      model.diversity.output = new Set([...model.diversity.output].filter((h) => headers.includes(h)));
      if (!headers.includes(model.diversity.sensitive)) model.diversity.sensitive = "";
    }
    if (model.diversity.quasi.size === 0 && headers.length > 0) model.diversity.quasi.add(headers[0]);
    if (model.diversity.output.size === 0) model.diversity.output = new Set(headers);
    if (!model.diversity.sensitive) {
      const rest = headers.filter((h) => !model.diversity.quasi.has(h));
      model.diversity.sensitive = rest[0] || headers[headers.length - 1] || "";
    }
    $("#diversity-quasi").innerHTML = pickerHtml("quasi", headers, model.diversity.quasi);
    $("#diversity-output").innerHTML = pickerHtml("output", headers, model.diversity.output);
    $("#diversity-sensitive").innerHTML = headers
      .map(
        (h) =>
          `<option value="${escapeHtml(h)}"${h === model.diversity.sensitive ? " selected" : ""}>${escapeHtml(h)}</option>`,
      )
      .join("");
  }

  // ----------------------------------------------------------- rendering ----

  function outcomeCardK(title, outcome, budgetLabel) {
    const tone = outcome.ok ? "ok" : "bad";
    const csv = outcome.csv;
    return (
      `<div class="card ${tone}">` +
      `<div class="card-head"><span class="card-title">${escapeHtml(title)}</span>${badge(outcome.reason, tone)}</div>` +
      `<div class="tiles">` +
      tile("input_rows", outcome.input_rows) +
      tile("released_rows", outcome.released_rows) +
      tile("suppressed_rows", outcome.suppressed_rows) +
      tile("small_groups", outcome.small_groups) +
      tile("min_released_group", outcome.min_released_group) +
      `</div>` +
      `<code class="report">${escapeHtml(outcome.report)}</code>` +
      (csv !== null
        ? csvBlock(csv, "放行的 CSV（只含 output_columns）")
        : `<p class="empty-note"><strong>未输出 CSV。</strong>${escapeHtml(reasonText(outcome.reason))}</p>`) +
      `</div>`
    );
  }

  function renderKanon(res, req) {
    const out = $("#kanon-out");
    let html = "";
    html += outcomeCardK(
      `按你的预算 · max_suppressed = ${req.max_suppressed}`,
      res.released,
      req.max_suppressed,
    );
    if (req.max_suppressed !== 0) {
      html += outcomeCardK("对照：同一份数据、同一计划，但预算为 0", res.blocked, 0);
    }
    if (res.released.ok) {
      html +=
        `<div class="explain">k = ${req.k}：组大小 ≥ k 的等价类被保留，其余整组抑制。` +
        `这里抑制了 <b>${res.released.suppressed_rows}</b> 行（${res.released.small_groups} 个小组），预算上限 ${req.max_suppressed} 够用，所以放行。` +
        `把预算改成 ${res.released.suppressed_rows - 1 < 0 ? 0 : res.released.suppressed_rows - 1} 看看会发生什么。</div>`;
    } else if (res.released.reason === "suppression_budget_exceeded") {
      html +=
        `<div class="explain">需要抑制 <b>${res.released.suppressed_rows}</b> 行才能满足 k = ${req.k}，但预算只有 ${req.max_suppressed}。` +
        `库的选择是<b>整次拒绝</b>而不是少抑制几行——所以 <code>csv</code> 是 <code>null</code>。</div>`;
    } else if (res.released.reason === "no_rows_remaining") {
      html += `<div class="explain">每个等价类都小于 k = ${req.k}，全部行都会被抑制，没有可发布的行，所以整次拒绝。</div>`;
    } else {
      html += `<div class="explain">发布被拒绝：<code>${escapeHtml(res.released.reason)}</code> — ${escapeHtml(reasonText(res.released.reason))}</div>`;
    }
    html += parsedTable(res.table, "当前输入");
    out.innerHTML = html;
  }

  function labelMap(table, idColumn, quasiColumns) {
    const headers = table.headers;
    const idx = (name) => headers.indexOf(name);
    const idIdx = idx(idColumn);
    const qIdx = quasiColumns.map(idx).filter((i) => i >= 0);
    const map = new Map();
    if (idIdx < 0) return map;
    for (const row of table.rows) {
      const label = qIdx.length ? qIdx.map((i) => row[i] ?? "").join(" · ") : "（无准标识列）";
      map.set(row[idIdx], label);
    }
    return map;
  }

  function renderComposition(res, req) {
    const out = $("#composition-out");
    let html = "";

    if (!res.left_valid || !res.right_valid || !res.audit) {
      html +=
        `<div class="card bad">` +
        `<div class="card-head"><span class="card-title">无法审计：至少一侧无法构建发布快照</span>${badge("population_mismatch", "bad")}</div>` +
        `<p class="panel-note" style="margin:8px 0 0">` +
        `left_valid = <code>${res.left_valid}</code> · right_valid = <code>${res.right_valid}</code>。` +
        `构建 <code>linkage_snapshot</code> 要求：每张表恰好一行一个主体、id 非空且不重复、所有 QI 非空、行宽和表头一致、<code>id</code> 列存在且不在 QI 里。</p>` +
        `<p class="empty-note" style="margin-top:8px">${escapeHtml(res.message || "")}</p>` +
        `</div>`;
      html +=
        `<details class="parsed"><summary>查看输入表</summary>` +
        tableSimple(res.left_table) +
        tableSimple(res.right_table) +
        `</details>`;
      out.innerHTML = html;
      return;
    }

    const audit = res.audit;
    const ok = audit.status === "allowed";
    const tone = ok ? "ok" : "bad";

    html +=
      `<div class="card ${tone}">` +
      `<div class="card-head"><span class="card-title">组合交集审计 · k = ${req.k}</span>${badge(audit.status, tone)}</div>` +
      `<div class="tiles">` +
      tile("subjects", audit.subjects) +
      tile("individually_below_k", audit.individually_below_k) +
      tile("intersection_below_k", audit.intersection_below_k) +
      tile("minimum_intersection", audit.minimum_intersection) +
      `</div>` +
      `<code class="report">${escapeHtml(audit.report)}</code>` +
      `<p class="empty-note">${escapeHtml(reasonText(audit.status))}</p>` +
      `</div>`;

    if (ok) {
      html +=
        `<div class="explain">两侧发布各自合规，<b>并且</b>按 <code>id</code> 对齐后每个交集群仍然 ≥ k = ${req.k}：` +
        `最小交集大小是 <b>${audit.minimum_intersection}</b>。组合审计通过。</div>`;
    } else if (audit.status === "intersection_below_k") {
      html +=
        `<div class="explain">各自单独看都满足 k = ${req.k}（<code>individually_below_k = ${audit.individually_below_k}</code>），` +
        `但两边按人取交集后，<b>${audit.intersection_below_k}</b> / ${audit.subjects} 个人落到了 &lt; k 的交集群，` +
        `最小交集只有 <b>${audit.minimum_intersection}</b>。这就是“组合发布”的额外风险。</div>`;
    } else if (audit.status === "population_mismatch") {
      html += `<div class="explain">两次发布的被审计人口或 ID 不一致，审计拒绝比较，而不是悄悄丢掉对不上的人。</div>`;
    } else if (audit.status === "invalid_k") {
      html += `<div class="explain">k = ${req.k} 小于 2，无法做匿名性审计。</div>`;
    }

    // Per-subject view: reconstruct display labels from the input tables.
    const leftLabels = labelMap(res.left_table, "id", req.left_quasi);
    const rightLabels = labelMap(res.right_table, "id", req.right_quasi);
    const rowsHtml = res.details
      .map((d) => {
        const badIndividual = d.left_size < req.k || d.right_size < req.k;
        const badIx = d.intersection_size < req.k;
        return (
          `<tr class="${badIx ? "flag" : ""}">` +
          `<td class="mono">${escapeHtml(d.subject)}</td>` +
          `<td class="mono">${escapeHtml(leftLabels.get(d.subject) ?? d.left_group)}</td>` +
          `<td class="mono">${d.left_size}</td>` +
          `<td class="mono">${escapeHtml(rightLabels.get(d.subject) ?? d.right_group)}</td>` +
          `<td class="mono">${d.right_size}</td>` +
          `<td class="mono"><span class="pill ${badIx ? "bad" : "ok"}">${d.intersection_size}</span></td>` +
          `<td>${badIndividual ? '<span class="pill bad">个体 &lt; k</span>' : '<span class="pill ok">个体 ≥ k</span>'}</td>` +
          `</tr>`
        );
      })
      .join("");

    html +=
      `<div class="card">` +
      `<div class="card-head"><span class="card-title">逐主体对照（由 <code>linkage_snapshot</code> 的公开字段计算）</span></div>` +
      `<p class="panel-note" style="margin-bottom:8px">左/右分组标签是把该主体的准标识列值用 <code> · </code> 连起来；大小数字来自 left/right 等价类与两者的交集。</p>` +
      `<div class="tbl-wrap"><table><thead><tr>` +
      `<th>subject (id)</th><th>左 · ${escapeHtml(req.left_quasi.join(", "))}</th><th>左组大小</th>` +
      `<th>右 · ${escapeHtml(req.right_quasi.join(", "))}</th><th>右组大小</th>` +
      `<th>交集大小</th><th>单次发布</th>` +
      `</tr></thead><tbody>${rowsHtml}</tbody></table></div>` +
      `</div>`;

    html += parsedTable(res.left_table, "左表");
    html +=
      `<details class="parsed"><summary>查看右表 · ${res.right_table.row_count} 行 × ${res.right_table.headers.length} 列</summary>` +
      tableSimple(res.right_table) +
      `</details>`;

    out.innerHTML = html;
  }

  function tableSimple(table) {
    if (!table) return "";
    return (
      `<div class="tbl-wrap"><table><thead><tr><th>#</th>${table.headers
        .map((h) => `<th class="mono">${escapeHtml(h)}</th>`)
        .join("")}</tr></thead><tbody>${table.rows
        .map(
          (row, i) =>
            `<tr><td class="mono" style="color:#94a3b8">${i + 1}</td>${row
              .map((c) => `<td class="mono">${escapeHtml(c)}</td>`)
              .join("")}</tr>`,
        )
        .join("")}</tbody></table></div>`
    );
  }

  function diversityCard(title, outcome, extraNote) {
    const tone = outcome.ok ? "ok" : "bad";
    return (
      `<div class="card ${tone}">` +
      `<div class="card-head"><span class="card-title">${escapeHtml(title)}</span>${badge(outcome.reason, tone)}</div>` +
      `<div class="tiles">` +
      tile("input_rows", outcome.input_rows) +
      tile("released_rows", outcome.released_rows) +
      tile("suppressed_rows", outcome.suppressed_rows) +
      tile("small_groups", outcome.small_groups) +
      tile("non_diverse_groups", outcome.non_diverse_groups) +
      tile("min_released_group", outcome.min_released_group) +
      tile("min_released_diversity", outcome.min_released_diversity) +
      `</div>` +
      `<code class="report">${escapeHtml(outcome.report)}</code>` +
      (outcome.csv !== null
        ? csvBlock(outcome.csv, "放行的 CSV")
        : `<p class="empty-note"><strong>未输出 CSV。</strong>${escapeHtml(reasonText(outcome.reason))}</p>`) +
      (extraNote ? `<p class="empty-note">${extraNote}</p>` : "") +
      `</div>`
    );
  }

  function renderDiversity(res, req) {
    const out = $("#diversity-out");
    let html = "";
    html += diversityCard(
      `distinct l-diversity · l = ${req.l} · 预算 ${res.distinct_budget}`,
      res.distinct,
      "要求每个等价类里至少有 l 个不同的敏感值。",
    );
    html += diversityCard(
      `entropy l-diversity · l = ${req.l} · 预算 ${res.entropy_budget}`,
      res.entropy,
      "要求每个等价类的敏感值熵 ≥ log₂(l) 位；被一个值主导的组即使“有两个取值”也可能不达标。",
    );
    html += diversityCard(
      `entropy l-diversity · 严格对照（预算 ${res.strict_budget}）`,
      res.entropy_strict,
      "同样的计划、预算为 0：只要需要抑制任何一行就被拒绝。",
    );

    if (res.entropy.ok && !res.distinct.ok) {
      html += `<div class="explain">注意：distinct 拒绝了这份数据，而 entropy 放行了——说明这里的问题不是“取值不够多”，请结合上面的报告看具体组。</div>`;
    } else if (res.distinct.ok && res.entropy.reason === "no_rows_remaining") {
      html += `<div class="explain">distinct 放行了，但 entropy 把全部组都判为不达标：这份数据里有“取值够多、但分布被一个值主导”的组（或同质组）。</div>`;
    } else if (res.distinct.ok && res.entropy.ok && res.entropy.released_rows < res.distinct.released_rows) {
      html += `<div class="explain">distinct 放行 ${res.distinct.released_rows} 行；entropy 只放行 ${res.entropy.released_rows} 行，抑制了 ${res.entropy.suppressed_rows} 行（其中 ${res.entropy.non_diverse_groups} 个组“取值够多但分布不够均匀”）。这份 8 行数据里 age=30 组就是如此：两个取值，但 3:1 的分布只有约 0.81 bits &lt; log₂(2) = 1 bit。</div>`;
    } else if (res.distinct.ok && res.entropy.ok) {
      html += `<div class="explain">这次 distinct 和 entropy 都放行；可以改一下数据，让某个组“有两个取值但分布一边倒”，看两者如何分道扬镳。</div>`;
    }

    html += parsedTable(res.table, "当前输入");
    out.innerHTML = html;
  }

  // --------------------------------------------------------------- actions ----

  function runKanon() {
    if (!bridge) return;
    const csv = $("#kanon-csv").value;
    const k = parseInt($("#kanon-k").value, 10);
    const max = parseInt($("#kanon-budget").value, 10);
    const req = {
      csv,
      quasi: readChecked($("#kanon-quasi")),
      output: readChecked($("#kanon-output")),
      k: Number.isFinite(k) ? k : 2,
      max_suppressed: Number.isFinite(max) ? max : 0,
    };
    try {
      const res = bridge.call("web_run_kanon", JSON.stringify(req));
      renderKanon(res, req);
    } catch (err) {
      $("#kanon-out").innerHTML = `<div class="err">运行失败：${escapeHtml(err && err.stack ? err.stack : err)}</div>`;
    }
  }

  function runComposition() {
    if (!bridge) return;
    const k = parseInt($("#composition-k").value, 10);
    const req = {
      left_csv: $("#composition-left-csv").value,
      right_csv: $("#composition-right-csv").value,
      left_quasi: readChecked($("#composition-left-quasi")),
      right_quasi: readChecked($("#composition-right-quasi")),
      k: Number.isFinite(k) ? k : 2,
    };
    try {
      const res = bridge.call("web_run_composition", JSON.stringify(req));
      renderComposition(res, req);
    } catch (err) {
      $("#composition-out").innerHTML = `<div class="err">运行失败：${escapeHtml(err && err.stack ? err.stack : err)}</div>`;
    }
  }

  function runDiversity() {
    if (!bridge) return;
    const k = parseInt($("#diversity-k").value, 10);
    const l = parseInt($("#diversity-l").value, 10);
    const req = {
      csv: $("#diversity-csv").value,
      quasi: readChecked($("#diversity-quasi")),
      output: readChecked($("#diversity-output")),
      sensitive: $("#diversity-sensitive").value,
      k: Number.isFinite(k) ? k : 2,
      l: Number.isFinite(l) ? l : 2,
    };
    try {
      const res = bridge.call("web_run_diversity", JSON.stringify(req));
      renderDiversity(res, req);
    } catch (err) {
      $("#diversity-out").innerHTML = `<div class="err">运行失败：${escapeHtml(err && err.stack ? err.stack : err)}</div>`;
    }
  }

  let timer = null;
  function schedule(run) {
    clearTimeout(timer);
    timer = setTimeout(run, 220);
  }

  function applyPreset(name) {
    const preset = PRESETS[name];
    if (!preset) return;
    if (preset.tab === "kanon") {
      $("#kanon-csv").value = preset.csv;
      $("#kanon-k").value = preset.k;
      $("#kanon-budget").value = preset.max;
      syncKanonPickers(preset);
      runKanon();
    } else if (preset.tab === "composition") {
      $("#composition-left-csv").value = preset.leftCsv;
      $("#composition-right-csv").value = preset.rightCsv;
      $("#composition-k").value = preset.k;
      syncCompositionPickers(preset);
      runComposition();
    } else if (preset.tab === "diversity") {
      $("#diversity-csv").value = preset.csv;
      $("#diversity-k").value = preset.k;
      $("#diversity-l").value = preset.l;
      syncDiversityPickers(preset);
      runDiversity();
    }
  }

  // ---------------------------------------------------------------- wiring ----
  function initTabs() {
    const tabs = $$(".tab");
    const panels = $$(".tabpanel");
    const select = (id) => {
      for (const t of tabs) {
        const on = t.id === "tab-" + id;
        t.setAttribute("aria-selected", on ? "true" : "false");
      }
      for (const p of panels) p.hidden = p.id !== "panel-" + id;
      const hash = "#panel-" + id;
      if (location.hash !== hash) history.replaceState(null, "", hash);
    };
    for (const t of tabs) t.addEventListener("click", () => select(t.id.slice(4)));
    for (const a of $$("a[data-goto]")) {
      a.addEventListener("click", (e) => {
        e.preventDefault();
        select(a.dataset.goto);
      });
    }
    const fromHash = (location.hash || "").replace("#panel-", "");
    if (["kanon", "composition", "diversity"].includes(fromHash)) select(fromHash);
    return select;
  }

  function wireTab(id, run) {
    const panel = $("#panel-" + id);
    panel.addEventListener("input", (e) => {
      const tag = e.target.tagName;
      if (tag === "TEXTAREA") {
        if (id === "kanon") syncKanonPickers();
        if (id === "composition") syncCompositionPickers();
        if (id === "diversity") syncDiversityPickers();
      }
      schedule(run);
    });
    panel.addEventListener("change", () => schedule(run));
    panel.addEventListener("click", (e) => {
      const btn = e.target.closest("[data-preset]");
      if (btn) applyPreset(btn.dataset.preset);
    });
    const runBtn = $("#" + id + "-run");
    if (runBtn) runBtn.addEventListener("click", run);
  }

  async function init() {
    initTabs();
    wireTab("kanon", runKanon);
    wireTab("composition", runComposition);
    wireTab("diversity", runDiversity);

    const ok = await loadWasm();
    if (!ok) return;

    applyPreset("kanon-example");
    applyPreset("composition-example");
    applyPreset("diversity-example");
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }
})();
