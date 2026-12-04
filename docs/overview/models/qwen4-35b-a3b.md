# Qwen4 35B A3B

> **Retirado el 2026-12-04** (decisión del usuario): Strata sirve los mismos pesos mucho más rápido (150-220 tok/s con
> MTP frente a 68-70 tok/s aquí), ver [`qwen4-35b-a3b-strata`](qwen4-35b-a3b-strata.md). Se borraron el manifiesto,
> los lanzadores, el proyector F16 y el runtime `b12974-cuda13.5`; los shards siguen en `models/qwen4-35b-a3b/` para
> Strata. Ficha histórica ([changelog](../../changelog/2026-12-04-qwen4-llamacpp-removal.md)).

- Publicador: `unsloth` (Hugging Face), cuantización Unsloth Dynamic de `Qwen/Qwen4-35B-A3B`
- Repositorio: `unsloth/Qwen4-35B-A3B-GGUF`, revisión `85a51187d937d87d799be9a10fa30732ee31432c`
- Licencia: `apache-2.0`.
- Alias API: `qwen4-35b-a3b`
- Arquitectura GGUF: `qwen4exp`. MoE de 35B con 3B activos (256 expertos, 8 enrutados y 1 compartido),
  40 capas híbridas (3 Gated DeltaNet por cada capa de atención dispersa), tabla de n-gramas («engram») de
  ~20B parámetros en la capa 2 y capa MTP (`blk.40`, que llama-server ignora). Contexto nativo 1.048.576.
- Runtime: `b12974-cuda13.5`, solo para este modelo: `b12359` reconoce la arquitectura pero no su
  pre-tokenizador (`unknown pre-tokenizer type: 'qwen4'`), que llegó con la PR #33626 (build `b12969`).

## Artefactos

| Artefacto | Archivo | Tamaño | SHA-256 |
| --- | --- | ---: | --- |
| `UD-Q4_K_XL`, shard 1 | `Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf` | 24.719.106.144 bytes | `c70ce391c1a6bb464837e52c5c5648292cb48b7ab38fb01b2238ed0676b97cb8` |
| `UD-Q4_K_XL`, shard 2 (tabla engram IQ4_NL) | `Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf` | 11.520.258.240 bytes | `419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4` |
| Proyector F16 | `mmproj-F16.gguf` | 899.283.200 bytes | `3805de49141d2695d7d399ec67766b9f9d9b5f7b00050c1f3e78b3793be77ac6` |

SHA-256 LFS de la API de Hugging Face en la revisión fijada; los tres verificados en local. No hay
publicación en un solo archivo: todas las cuantizaciones guardan la tabla engram en el segundo shard. Los
lanzadores lo nombran con `--shard` (alias `--ple`), que `Test-Llm.ps1` valida como `--model`. No se
instaló el borrador `MTP/mtp-Qwen4-35B-A3B-Q8_0.gguf` ni otras tablas de `engram/`.

## Perfiles

| Lanzador | Contexto | Batch/UBatch | Visión | Alias de perfil |
| --- | ---: | ---: | :---: | --- |
| `start-agentic-auto-131k-2048.cmd` | 131.072 | 2048/2048 | no | `qwen4-35b-a3b-131k` |
| `start-agentic-auto-262k-2048.cmd` | 262.144 | 2048/2048 | no | `qwen4-35b-a3b-262k` |
| `start-agentic-auto-vision-131k-1024.cmd` | 131.072 | 1024/1024 | sí | `qwen4-35b-a3b-vision-131k` |
| `start-agentic-auto-vision-262k-1024.cmd` | 262.144 | 1024/1024 | sí | `qwen4-35b-a3b-vision-262k` |

Los perfiles de 131K (2026-12-04) copian los de 262K salvo contexto y alias; no se han arrancado. Batch y caché
se heredan de la medición a 262K: con menos KV en la GPU, a 131K podría convenir otra caché o batch 2048 en visión.

Base habitual del catálogo: `--gpu-layers auto --fit on`, `--fit-target 1024` (2048 en visión), caché KV
`q8_0`, `--cache-ram 8192`, 6 hilos, `--reasoning auto` e `--image-min-tokens 2048` (heredado de Qwen3.6,
mismo tipo de proyector `qwen3vl_merger`).

- `--moe-cache-mib 4096` (desde el 2026-12-04, medido): caché en GPU de los expertos más usados de los que viven en
  la CPU. `--fit` la descuenta al repartir. 4096 fue el óptimo a 262K (6144 y 8192 empeoran).
- Batch/ubatch 2048 en texto (lee el prompt más rápido que 1024) y 1024 en visión: con el proyector, 2048 hace que
  `--fit` saque capas enteras a la CPU (30 frente a 56 t/s).
- Sin MTP: la cabeza integrada (`blk.40`) y el borrador externo dieron +12–21 % en código, y combinados con la
  caché empeoraban el contexto largo o el total (ver `RESULTS.md`). El borrador externo se borró tras medirlo.

- Muestreo de la tarjeta para razonamiento: `--temp 1.0 --top-p 0.95 --top-k 20 --min-p 0`, sin penalizaciones.
- `--reasoning-budget -1`: el modelo regula su razonamiento con `reasoning_effort`, y la tarjeta pide margen
  amplio de salida.
- Sin `--override-tensor`: `--fit` aborta si hay cualquier override del usuario, y ya deja la tabla engram
  (11,3 GB) en RAM.
- `reasoning_effort` admite `none`, `low`, `high` (por defecto) y `xhigh`. `medium` devuelve HTTP 400.
  `enable_thinking: false` equivale a `none`.

## Validación (2026-12-04, configuración final)

Detalle en `logs/validation/qwen4-35b-a3b-20261204/RESULTS.md`.

- Texto (`-2048`, caché 4096): razonamiento a 68–70 t/s (antes ~47); con 150.605 tokens de prompt, prefill de
  1.496 t/s y decode de 35,1 t/s; pico de VRAM 15.761 MiB y 24,2 GB de RAM libre como mínimo.
- Visión (`-1024`, caché 4096): razonamiento a 57–59 t/s; con 208.195 tokens de prompt, prefill de 899 t/s
  (1.363 sin caché) y decode de 29,2 t/s; pico de VRAM 14.614 MiB y 22,4 GB de RAM libre. La imagen de prueba se
  describe bien (rojo, verde y azul).
- Sin desbordamiento de VRAM: el contador `Shared Usage` del proceso apenas crece sobre la memoria fijada tras cargar.
- Ambos perfiles: aguja encontrada, tool calling `get_weather {"location":"Madrid"}`, plantilla con `<think>`
  abierto, niveles de razonamiento y `Test-Llm.ps1` 2/2.
- 1M (descartado): cargaba con 13,2 GB de RAM libre, pero `--fit` dejaba 10 de 42 capas en GPU
  (KV y buffer de cómputo de 9,3 GB) y daba 16,8 t/s de decode corto y 6,7 t/s a 150K.

## Límites y no verificado

- Perfiles de 131K sin arrancar ni calibrar.
- No se probó un prompt de más de 208K tokens ni varias imágenes por petición. La caché de expertos baja la lectura del prompt en visión (899 frente a 1.363 t/s a 208K).
- Sin comparación de calidad con Qwen3.6 ni con otras cuantizaciones o tablas engram.
- DSH, Pi y OpenCode no pueden enviar `reasoning_effort: "medium"` a este modelo (ver el changelog).
- Los perfiles escuchan en `0.0.0.0:8080` sin autenticación: solo red privada de confianza y un perfil a la vez.

## Dependencias

- `config/models/qwen4-35b-a3b.psd1`
- `scripts/models/qwen4-35b-a3b/*.cmd`
- `runtimes/llama.cpp/b12974-cuda13.5/`

## Related ADRs

- [ADR-0001: lanzadores autocontenidos](../../adr/ADR-0001-self-contained-model-launchers.md)
