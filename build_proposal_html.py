"""Generate _proposal.html + 项目申报书.pdf from 项目申报书.md (single A4 page, print CSS)."""
import io
import re
import subprocess
import sys

SRC = r"F:\dsh默认工作区\moonbit-hackathon\项目申报书.md"
HTML = r"F:\dsh默认工作区\moonbit-hackathon\_proposal.html"
PDF = r"F:\dsh默认工作区\moonbit-hackathon\项目申报书.pdf"
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"

text = io.open(SRC, encoding="utf-8").read()

def inline(s: str) -> str:
    s = s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    s = re.sub(r"\[([^\]]+)\]\((https?://[^)]+)\)", r'<a href="\2">\1</a>', s)
    s = re.sub(r"`([^`]+)`", r"<code>\1</code>", s)
    s = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", s)
    return s

lines = text.splitlines()
out = []
out.append("""<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<title>项目申报书 - moonbit-hackathon</title>
<style>
  @page { size: A4; margin: 8mm 10mm; }
  * { box-sizing: border-box; }
  body { font-family: "Microsoft YaHei","微软雅黑",sans-serif; font-size: 8.6pt; line-height: 1.18; color: #1a1a1a; margin: 0; }
  h1 { font-size: 13pt; margin: 0 0 2px; text-align: center; letter-spacing: 1px; }
  .sub { text-align: center; color: #666; font-size: 8pt; margin-bottom: 4px; }
  h2 { font-size: 9.6pt; margin: 4px 0 1px; color: #111; }
  h2 .num { color: #2b6cb0; margin-right: 4px; }
  p { margin: 2px 0; text-align: justify; }
  table { width: 100%; border-collapse: collapse; margin: 3px 0; font-size: 7.6pt; }
  th, td { border: 1px solid #bbb; padding: 2px 5px; text-align: left; vertical-align: top; }
  th { background: #f2f5f9; font-weight: 600; width: 16%; }
  code { font-family: Consolas, "Courier New", monospace; font-size: 7.7pt; background: #f5f5f5; padding: 0 2px; border-radius: 2px; }
  ul { margin: 2px 0 2px 15px; padding: 0; }
  li { margin: 0 0 1px 0; }
  a { color: #2b6cb0; text-decoration: none; word-break: break-all; }
</style>
</head>
<body>
<h1>项目申报书</h1>
<div class="sub">2026 MoonBit 国产基础软件开源大赛 · 12 月黑客松 · 新项目申报</div>
""")

i = 0
n = len(lines)
in_list = False
while i < n:
    line = lines[i].rstrip()
    if not line.strip():
        i += 1
        continue
    if line.startswith("# 项目申报书"):
        i += 1
        continue
    m = re.match(r"^## (\d+)\.\s*(.+)$", line)
    if m:
        if in_list:
            out.append("</ul>")
            in_list = False
        out.append(f'<h2><span class="num">{m.group(1)}.</span>{inline(m.group(2))}</h2>')
        i += 1
        continue
    if line.startswith("| "):
        if in_list:
            out.append("</ul>")
            in_list = False
        rows = []
        while i < n and lines[i].strip().startswith("|"):
            rows.append([c.strip() for c in lines[i].strip().strip("|").split("|")])
            i += 1
        header, body = rows[0], [r for r in rows[1:] if not all(set(c) <= set("-: ") for c in r)]
        out.append("<table><thead><tr>" + "".join(f"<th>{inline(c)}</th>" for c in header) + "</tr></thead><tbody>")
        for r in body:
            out.append("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>")
        out.append("</tbody></table>")
        continue
    if line.startswith("- "):
        if not in_list:
            out.append("<ul>")
            in_list = True
        out.append(f"<li>{inline(line[2:])}</li>")
        i += 1
        continue
    if in_list:
        out.append("</ul>")
        in_list = False
    out.append(f"<p>{inline(line)}</p>")
    i += 1
if in_list:
    out.append("</ul>")
out.append("</body></html>")

io.open(HTML, "w", encoding="utf-8").write("\n".join(out))
print("html written")

subprocess.run([CHROME, "--headless=new", "--disable-gpu", f"--print-to-pdf={PDF}", "--no-pdf-header-footer", "file:///" + HTML.replace("\\", "/")], check=True)
print("pdf written")
