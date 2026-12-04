# 2026-12-04 - Retirada de 14 modelos de llama.cpp

**Qué**: Se borran los lanzadores, manifiestos, pesos y entradas de `config/catalog.psd1` de 14 modelos: `tiel-coder-35b-a3b`,
`nail-qwen3.6-35b-a3b`, `occult-nail-1.0-35b-a3b`, `cyber-tiel-coder-35b-a3b`, `nemotron-3.5-lightning-30b-a3b`, `flint`,
`apex-35b-v1.0`, `lfm3-1.7b`, `lfm3-vl-2b`, `lfm3-audio-2b`, `lfm3-omni-2b`, `qwen3.6-35b-a3b`, `ornith-1.5-9b` y
`gemma-4-26b-a4b-it-qat` (45 rutas, 198,8 GB liberados). En `experimental/` se borran `Start-Assistant.cmd`,
`Start-Assistant.ps1` y los dos lanzadores de `occult-nail-1.0-35b-a3b`.

El catálogo de llama.cpp queda con `gemma-4-12b-it-qat`, `gemma-4-12b-uncensored-balanced` y `gemma-4-e4b-it-qat`. Salen de
Pi, OpenCode (los dos perfiles), DSH (repositorio y global), el espejo y los clientes de WSL los 16 alias que seguían
registrados (`occult-nail-1.0-35b-a3b-*`, `cyber-tiel-coder-35b-a3b-*`, `qwen3.6-35b-a3b-*` y `gemma-4-26b-a4b-it-qat-*`,
cada uno a 131K y 262K, con y sin visión). Los clientes listan 38 alias.

**Por qué**: Decisión del usuario, que eligió los modelos en un selector. El uso real se ha movido a Strata (Qwen4, Flash-Next
e Inkling), Basalt y Gemma 4. `Start-Assistant` y los lanzadores experimentales de Occult-Nail ya no se usaban: el redactor de
ComfyUI arranca desde el 2026-11-21 el lanzador experimental de `gemma-4-12b-uncensored-balanced`, que se conserva.

**Se conserva**: las fichas (históricas, con nota de retirada), los changelogs, los logs y el runtime `b12359-cuda13.5`, que
usan los tres Gemma. También los pesos de `gemma-4-26b-a4b-uncensored-balanced` (HauhauCS) con su lanzador de `experimental/`,
que no estaban en la selección. `AGENTS.md` toma como lanzadores de referencia los de `gemma-4-12b-it-qat`; los MoE retirados
siguen en el historial git de `local-inference-setup`.

**Dónde**: `config/`, `scripts/models/`, `models/`, `experimental/`, `README.md`, `AGENTS.md`, `handoff.md`,
`docs/overview/model-management.md` y las fichas de los 14 modelos.

## Validación

- `Test-Llm.ps1 -ConfigurationOnly -RequireInstalledFiles`: 14 de 14 perfiles (los tres Gemma).
- `Test-ModelIntegrity.ps1`: 8 de 8 artefactos.
- Paridad de alias: 38 servidos y 38 en Pi, en los dos perfiles de OpenCode y en DSH (repositorio y global). En WSL, Pi y
  OpenCode tienen los mismos 38; de `model.json` salieron `occult-nail-1.0-35b-a3b-131k` (reciente y favorito) y su variante.
