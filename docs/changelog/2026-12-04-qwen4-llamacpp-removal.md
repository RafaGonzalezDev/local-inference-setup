# 2026-12-04 - Baja de Qwen4 en llama.cpp y razonamiento sin presupuesto en Qwen4 de Strata

**Qué**:

- Se retiran los modelos de llama.cpp `qwen4-35b-a3b` y `qwen4-35b-a3b-uncensored`: entradas de `config/catalog.psd1`,
  manifiestos `config/models/qwen4-35b-a3b{,-uncensored}.psd1`, los ocho lanzadores (texto y visión a 131K y 262K), los
  proyectores F16 que solo usaban ellos (`mmproj-F16.gguf` y `mmproj-Qwen4-35B-A3B-F16.gguf`, 0,84 GB cada uno) y el
  runtime `b12974-cuda13.5` (0,79 GB), que solo usaban ellos. `Install-LlamaRuntime.ps1 -Version b12974` lo reinstala.
- Los alias `qwen4-35b-a3b-{131k,262k,vision-131k,vision-262k}` y sus equivalentes `qwen4-35b-a3b-uncensored-*` salen de
  Pi, OpenCode (los dos perfiles), DSH (repositorio y global), el espejo y los clientes de WSL. Los clientes listan 54 alias.
- En las 16 entradas de Qwen4 en Strata de los clientes:
  - Pi y OpenCode dejan de enviar `thinking_budget_tokens` (Pi pierde `compat.thinkingTokenBudgetField`; las variantes de
    OpenCode conservan solo `reasoningEffort`). El razonamiento lo regula el nivel de esfuerzo.
  - El límite de salida (`maxTokens` en Pi y DSH, `limit.output` en OpenCode) pasa a 32.768 (131K), 65.536 (262K),
    131.072 (512K) y 262.144 (1M), en texto y visión.

**Por qué**:

- Decisión del usuario: Strata sirve los mismos pesos mucho más rápido (150-220 tok/s con MTP frente a 68-70 tok/s en
  llama.cpp), así que los perfiles de llama.cpp ya no aportan.
- La tarjeta de Qwen4-35B-A3B recomienda hasta 262.144 tokens de razonamiento y 131.072 de respuesta. Los clientes
  enviaban presupuestos de 1.024 a 12.288 tokens, heredados de los modelos de llama.cpp, y Strata 0.2.26 los aplica
  (`reasoning_budget` en `serve/server.py`): el razonamiento se cerraba muy pronto, incluso con `xhigh`.
- Los nuevos límites de salida son una propuesta: alrededor de un cuarto del contexto, para dejar sitio al prompt. Sin
  presupuesto, Strata limita el razonamiento a lo que deja libre la reserva de respuesta (un cuarto de `max_tokens`).

**Se conserva**: los pesos de `models/qwen4-35b-a3b/` y `models/qwen4-35b-a3b-uncensored/`, que usa Strata; las fichas de
llama.cpp (históricas, con nota de baja), sus changelogs y `logs/validation/qwen4-35b-a3b-20261204/`. `Test-Llm.ps1`
sigue validando `--shard`.

**Dónde**: `config/`, `scripts/setup/Install-LlamaRuntime.ps1`, `README.md`, `AGENTS.md`, `handoff.md`,
`strata/README.md`, los manifiestos de `strata/config/models/` y las fichas de Qwen4.

## Corrección en DSH (2026-12-05)

Strata seguía mostrando `thinking: N of budget 12288` con peticiones de DSH. DSH declaraba
`thinkingTokenBudgetField: thinking_budget_tokens` en el `compat` de todo el proveedor `llama-cpp`, y `dsh-llm-pi-ai`
(`resolveModelCompat`) hace que cada modelo herede esos campos uno a uno, sin poder anularlos; `thinkingBudgets` solo existe
a nivel de proveedor. El campo pasa del proveedor a las 14 entradas de Gemma 4, como en Pi y OpenCode. Así ni Qwen4 en
Strata ni Qwen3.8 Flash Next reciben presupuesto desde DSH. Copia previa:
`cordis.patch.yml.bak-20261205-000835-qwen4-strata-no-budget` (DSH global). DSH tiene que reiniciarse para aplicarlo.

## Validación

- `Test-Llm.ps1 -ConfigurationOnly -RequireInstalledFiles`: 52 de 52 perfiles de llama.cpp.
- `Test-ModelIntegrity.ps1 -RootDirectory .\strata`: 9 de 9 artefactos, incluidos los pesos de Qwen4.
- Paridad de alias: 54 servidos y 54 en Pi, en los dos perfiles de OpenCode y en DSH (repositorio y global), sin alias
  retirados. En WSL, Pi y OpenCode tienen los mismos 54, y en `opencode.json` solo cambió `provider.llamacpp.models`.
- No probado: ninguna petición real con los nuevos límites. No se ha medido la duración del razonamiento sin presupuesto.
