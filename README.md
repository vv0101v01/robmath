# RoB-Math 就是本目錄的模組（入口文件請見 README.mbt.md）

本 repo 的 **模組根目錄就是 `robmath`**；完整說明、驗收數字與重現指令都在
[`README.mbt.md`](README.mbt.md)（GitHub 只會自動渲染 `README.md`，故留此指標檔）。

| 你想看 | 去哪 |
|---|---|
| 45 個名詞總覽與驗收 | [`README.mbt.md`](README.mbt.md) |
| 名詞 16–30 完整報告 | [`report2.md`](report2.md) |
| 名詞 31–45 完整報告（含除錯／去重／減債／清死碼） | [`report3.md`](report3.md) |
| 45 名詞定義表（自動生成） | [`docs/requirements.md`](docs/requirements.md) |
| 343 個函式總表（功用／依賴／簡介） | [`docs/functions.md`](docs/functions.md) |
| 11 節自動計算報告 | [`docs/auto_report.md`](docs/auto_report.md) |

```bash
moon check --deny-warn     # 0 警告
moon test --target all     # 56/56（wasm/wasm-gc/js/native）
moon run cli -- suite      # 106/106
```
