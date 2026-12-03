import re, json, glob

files = [f for f in sorted(glob.glob('mbt/*.mbt')) if not f.endswith('_wbtest.mbt')]
pub, bodies = {}, {}
for f in files:
    src = open(f).read()
    for b in re.split(r'\n(?=///\|)', src):
        m = re.search(r'pub fn ([A-Za-z0-9_]+)(?:::([A-Za-z0-9_]+))?\s*[(<]', b)
        if not m:
            continue
        name = m.group(2) if m.group(2) else m.group(1)
        head = b.split('pub fn')[0]
        doc = " ".join(re.findall(r'///\s?(.*)', head))
        doc = re.sub(r'\s+', ' ', doc).replace('///|', '').strip(' /|')
        pub[name] = (f.split('/')[-1], doc)
        bodies[name] = "\n".join(l for l in b.splitlines() if not l.strip().startswith('///'))

names = set(pub)
calls = {}
for name, body in bodies.items():
    used = set()
    for other in names:
        if other == name or len(other) < 4:
            continue
        if re.search(r'(?<![A-Za-z0-9_])' + re.escape(other) + r'\s*[(::]', body):
            used.add(other)
    calls[name] = sorted(used)

json.dump({"pub": {k: {"file": v[0], "doc": v[1]} for k, v in pub.items()},
           "calls": calls}, open('/tmp/deps.json', 'w'), ensure_ascii=False)

order = ['r_core.mbt', 'r_kleene.mbt', 'r_lukasiewicz.mbt', 'r_belnap.mbt', 'r_hybrid.mbt',
         'r_entropy.mbt', 'r_halting.mbt', 'r_reach.mbt', 'r_opt.mbt',
         'r_info2.mbt', 'r_lyap2.mbt', 'r_cbf2.mbt', 'r_hinf2.mbt', 'r_temporal2.mbt',
         'r_reach3.mbt', 'r_inv3.mbt', 'r_lip3.mbt', 'r_risk3.mbt',
         'r_report.mbt', 'r_requirements.mbt']
req = {'r_core.mbt': '核心', 'r_kleene.mbt': 'R01', 'r_lukasiewicz.mbt': 'R02',
       'r_belnap.mbt': 'R03/05', 'r_hybrid.mbt': 'R04-06', 'r_entropy.mbt': 'R07-09/12',
       'r_halting.mbt': 'R10', 'r_reach.mbt': 'R11', 'r_opt.mbt': 'R13-15',
       'r_report.mbt': '報表',
       'r_requirements.mbt': '名詞表', 'r_info2.mbt': 'R16-18',
       'r_reach3.mbt': 'R31-38', 'r_inv3.mbt': 'R38-39', 'r_lip3.mbt': 'R40-42',
       'r_risk3.mbt': 'R43-45',
       'r_lyap2.mbt': 'R19-21', 'r_cbf2.mbt': 'R22-24',
       'r_hinf2.mbt': 'R25-27', 'r_temporal2.mbt': 'R28-30'}
infra = {'fmt_fixed', 'pad', 'pad_left', 'near', 'is_finite', 'is_nan', 'safe_log2', 'clamp'}
out = []
for f in order:
    for n in sorted(k for k, v in pub.items() if v[0] == f):
        deps = [c for c in calls[n] if c not in infra]
        ds = ', '.join('`%s`' % c for c in deps[:4])
        if len(deps) > 4:
            ds += ' +%d' % (len(deps) - 4)
        doc = re.sub(r'\[REQ-\d+\]', '', pub[n][1]).strip()
        doc = doc.replace('**', '')
        doc = re.sub(r'^#+\s*[0-9.]*\s*', '', doc).strip()
        doc = doc.split(' /// ')[0].strip()
        parts = [p for p in doc.split('。') if p.strip()]
        doc = parts[0] if parts else ''
        # 去掉「動詞性開頭」的過長描述
        doc = doc[:76]
        doc = doc.replace('|', '／').replace('→', '->')
        out.append('| `%s` | %s | %s | %s |' % (n, req[f], ds or '—', doc or '—'))

header = '''# 函式總表（自動抽取）

> 由 `tools/gen_table.py` 以**靜態分析**從原始碼抽取：`函式名`、所屬檔案／需求、呼叫到的其他本專案函式（依賴）、
> 以及每個函式第一行說明。共 %d 個公開函式。修改程式碼後重跑即可更新，**不手寫、不重複維護**。
>
> 「依賴」欄只列出本專案內的呼叫（`fmt_fixed`、`near`、`pad` 等格式化小工具已濾除以免雜訊）；
> `+N` 表示還有 N 個未列出的依賴。

| 函式 | 需求 | 依賴（本專案內呼叫） | 簡介 |
|---|---|---|---|
''' % len(out)
open('docs/functions.md', 'w').write(header + '\n'.join(out) + '\n')
print('\n'.join(out))
print('TOTAL', len(out))
