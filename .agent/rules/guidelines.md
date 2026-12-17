# Chronicle System Ruleset Guidelines

Shared FGU engine invariants, CoreRPG template conventions, XML/Lua layout rules, Git safety, and pre-`/reload` validation live in the **`fgu-dev`** plugin (`rules/AGENTS.md`). This file covers **Chronicle-specific** rules only.

## Naming, Encoding & Baseline
- **Baseline**: Layered on `CoreRPG` (`<importruleset source="CoreRPG" />`), derived from 5E (`Backup/5E`, `Backup/CoreRPG`).
- **File Suffix**: Ruleset-owned XML and Lua files use the `_chronicle` suffix (`*_chronicle.xml`, `*_chronicle.lua`, `strings/strings_chronicle.xml`).
- **XML Encoding**: Chronicle XML files use `encoding="iso-8859-1"`; stick to ASCII characters in XML and string resources.
- **Custom Code Comments & Placement**: Do **not** append inline `-- Adjusted` or `-- Added` comments to function signatures. Place custom functions that do not originate from upstream baseline scripts at the bottom of the file under `-- CHRONICLE CUSTOM SYSTEMS`.

## Testing
- Run `.agent/tests/run_tests.ps1` (executes the shared `fgu_validate.py` static validator followed by LuaJIT unit tests in `.agent/tests/test_*.lua`).

## Rule Reference Knowledge Base
- Reference PDFs live in `.agent/knowledge/`:
  - `Sword_Chronicle_Feudal_Fantasy_Roleplaying.pdf`
  - `SIFRP_Chronicle_of_Sorcery.pdf`
