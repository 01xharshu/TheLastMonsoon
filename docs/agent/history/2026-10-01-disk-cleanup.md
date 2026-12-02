# Disk cleanup

Updated: 2026-10-01T20:51:03.505274+05:30; root/current chat.

Status: COMPLETE. Scope: current checkout only. Initial Git status clean; no disposable caches or backups found.

Removed three unreferenced 2026-09-25 bow/spear/arrow review PNGs and their three import sidecars after confirming exact identity with retained 2026-09-23 Git blobs. Losslessly compressed 90 documentation PNGs. Recovered 20485580 bytes (19.54 MiB logical file size). All source/runtime assets, editable candidates and other task evidence preserved.

Verification: every modified PNG compared directly with HEAD: exact decompressed IDAT bytes and non-IDAT chunk equality; all chunk CRCs validated. Compression was bounded to the completed files; further screenshots remain candidates for future compression. No visual or runtime behavior changed. Manifest: (generated manifest retired). Commands: `git diff --check`; `python3 tools/check_agent_docs.py`. Next action: none for this cleanup; broader source/evidence deletion requires an asset-retention decision.

Follow-up IN_PROGRESS: improve PNG scanline filtering, preserve original non-IDAT chunks, verify exact decoded pixels before atomic replacement; next measure recovered allocated bytes.

Deletion milestone IN_PROGRESS: 170 unlinked world review PNGs selected (451552372 bytes); tracked in Git, regenerable captures only. Runtime/source/reference assets excluded. Next remove matching sidecars and verify linked evidence remains.

Follow-up COMPLETE — 2026-10-01T21:03:21.410109+05:30: removed 170 unlinked world-review PNGs and 166 matching import sidecars, recovering 451716397 bytes (430.79 MiB). Selection checked against project Markdown/HTML/GDScript/Python/JSON/scene/resource text; no direct filename references. Retained linked evidence, reports, videos, all source/runtime assets. No blanket conclusion that omitted frames have no historical review value: recoverable in Git HEAD, e.g. `git restore --source=HEAD -- docs/world/captures/<filename>`. Detailed deletion list: (generated manifest retired). Docs validator and diff whitespace check PASS. Checkout 2.4→2.0 GiB rounded; available filesystem space 11→12 GiB rounded. Next: none; completed requested additional space recovery.

Third pass IN_PROGRESS: remove unused docs-only media and generated reports; preserve direct documentation references and all game assets. Runtime source scan finds no docs resources loaded (one docs comment only). Next enumerate and delete unreferenced docs artifacts, then verify runtime-file hashes and links.

Pre-deletion milestone: 195 docs-only artifacts selected; exact tool-input/output filename references also preserved. Runtime/source hashes captured for 1928 tracked non-docs files. Next delete selected artifacts/sidecars and verify these hashes.

Third pass COMPLETE — 2026-10-01T21:45:10.682460+05:30: removed 195 unreferenced docs-only media/report artifacts plus 161 import sidecars; 154140155 bytes recovered (147.00 MiB). Manifest: (generated manifest retired). Every one of 1,928 tracked non-docs files has identical SHA-256 before/after; no code, scenes, game resources, editable assets, project settings or tool scripts changed. Files with exact references in docs, runtime or tools were retained, including runtime_export.json consumed by validate_arjun_equipment.gd. `python3 tools/check_agent_docs.py` PASS; `git diff --check` PASS. Runtime was not launched/imported to avoid regenerating a large .godot cache; file/hash verification establishes no game-file changes, not runtime playtest evidence. Next: none for current cleanup.

Fourth pass IN_PROGRESS — 2026-10-01T21:47:43.867072+05:30: reviewed remaining tool-referenced artifacts; reference_fit residual PNGs and runtime_export.json are tool inputs and retained. Other selected artifacts are only generated outputs, no docs/runtime consumers. Next delete output-only artifacts, check protected file hashes and documentation.

Fourth pass COMPLETE — 2026-10-01T21:48:12.554913+05:30: removed 25 output-only review artifacts and 17 sidecars; 40432344 bytes recovered (38.56 MiB). Manifest: (generated manifest retired). Confirmed all 1,928 tracked non-docs hashes unchanged. Documentation gate and diff whitespace PASS. Preserved comparison-script image inputs and validator runtime_export.json input. Outside docs: no backup/cache files found; WorkingAssets holds editable sources and their references/exports, not safely disposable based on filenames alone. Next action: none for this pass. Further substantial deletion requires retiring linked historical evidence or authoring candidates rather than classifying them as unused.
