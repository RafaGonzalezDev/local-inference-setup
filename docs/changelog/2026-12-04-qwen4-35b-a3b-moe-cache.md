# 2026-12-04 - Qwen4 35B A3B: caché de expertos en GPU y batch 2048 en texto

**Qué**: Los perfiles de `qwen4-35b-a3b` añaden `--moe-cache-mib 4096`. El de texto pasa a batch/ubatch 2048 y se
renombra a `start-agentic-auto-262k-2048.cmd`. El de visión sigue en 1024 (`start-agentic-auto-vision-262k-1024.cmd`).
Los alias (`qwen4-35b-a3b-262k` y `qwen4-35b-a3b-vision-262k`) y los clientes no cambian.

**Por qué**: Lo pidió el usuario tras comparar con Strata. A 262K, los expertos de 27 de 41 capas vivían en la CPU. La
caché guarda en la GPU los más usados de esos expertos, como la caché de Strata, y `--fit` la descuenta al repartir
(sin desbordamiento de VRAM, comprobado con el contador `Shared Usage`). Medido a 262K (`RESULTS.md`):

- Texto: razonamiento de ~47 a 68–70 t/s; código de 49,7 a 65,2 t/s; lectura de un prompt de 28K de 1.503 a 1.588 t/s;
  generación tras 28K de 38,9 a 42,8 t/s. Con 150K tokens, 1.496 t/s de lectura y 35,1 de generación (antes 1.579 y 36,7).
- Visión: con batch 2048 y el proyector, `--fit` sacaba capas enteras a la CPU (30 t/s), así que se queda en 1024:
  razonamiento a 57–59 t/s, pero con 208K tokens lee el prompt a 899 t/s (antes 1.363) y genera a 29,2 (antes 30,0).
- Descartados: caché de 6144 y 8192 (peor); MTP integrado o con borrador externo, solos (+12–21 % en código) o con la
  caché (peor en contexto largo). El borrador `MTP/mtp-Qwen4-35B-A3B-Q8_0.gguf` (SHA-256
  `397b01d27efe1fc0f3f53bafb33f9d4f065cb1c22d7e4b5d042823e03b571f89`) se descargó para medirlo y se borró.

**Dónde**: `scripts/models/qwen4-35b-a3b/`, `docs/overview/models/qwen4-35b-a3b.md`, `README.md`, `AGENTS.md`,
`handoff.md` y `logs/validation/qwen4-35b-a3b-20261204/`. Pi documenta las nuevas velocidades.

## Validación

- `Test-Llm.ps1 -ConfigurationOnly -RequireInstalledFiles` sin filtros: 54/54. `Test-Llm.ps1 -Model qwen4-35b-a3b`: 2/2.
- Calibración bajo carga y funcional (razonamiento, herramientas, español, imagen) de ambos lanzadores.
