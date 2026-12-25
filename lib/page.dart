// A page anyone can use (lib/page.dart): a form, the answer and the last 10, readable on a phone. Everything a user
// typed goes through esc(), so typed HTML shows as text and never runs.
String esc(Object? o) => '$o'.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;').replaceAll("'", '&#39;');

/// The error list of the no-JavaScript form (GET /check).
String errorsHtml(List<String> errs) =>
    '<!doctype html><html lang="en"><meta charset="utf-8"><title>Check the form</title><ul class="err">'
    '${errs.map((e) => '<li>${esc(e)}</li>').join()}</ul><p><a href="/">Back</a></p></html>';

String html(String title, Map<String, Map<String, Object>> fields, List<Map<String, dynamic>> recent) {
  final f = StringBuffer();
  fields.forEach((name, spec) {
    final opts = (spec['choices'] as List).map((c) => '<option>${esc(c)}</option>').join();
    f.write('<label>${esc(name)}<select name="${esc(name)}">$opts</select></label>');
  });
  final rows = recent.map((r) => '<tr><td>${esc(r['id'])}</td><td>${esc(r['input'])}</td><td>${esc(r['label'])}</td></tr>').join();
  return '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'
      '<title>${esc(title)}</title><style>body{font-family:system-ui,sans-serif;max-width:640px;margin:20px auto;padding:0 12px;background:#F8FAFC}'
      'form{display:grid;gap:8px;background:#fff;padding:14px;border-radius:12px}label{display:grid;gap:4px;font-size:14px}'
      'button{padding:10px;border:0;border-radius:8px;background:#0284C7;color:#fff;font-weight:600}table{width:100%;font-size:13px}</style></head><body>'
      '<h1>${esc(title)}</h1><form id="f">$f<label>API key<input name="key" type="password" required></label><button>Check</button></form>'
      '<p id="out"></p><h2>Last 10 answers</h2><table><tr><th>#</th><th>Input</th><th>Answer</th></tr>$rows</table>'
      "<script>document.getElementById('f').addEventListener('submit',async e=>{e.preventDefault();const d=Object.fromEntries(new FormData(e.target));"
      "const k=d.key;delete d.key;const r=await fetch('/api/predict',{method:'POST',headers:{'Content-Type':'application/json','X-API-Key':k},body:JSON.stringify(d)});"
      "const j=await r.json();document.getElementById('out').textContent=r.ok?(j.label+': '+j.why.join('; ')):(j.error||j.errors.join('; '));});</script></body></html>";
}
