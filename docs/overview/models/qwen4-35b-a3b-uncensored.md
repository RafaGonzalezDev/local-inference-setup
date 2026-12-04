# Qwen4 35B A3B Uncensored

> **Retirado el 2026-12-04** (decisión del usuario): Strata sirve el mismo GGUF mucho más rápido, ver
> [`qwen4-35b-a3b-uncensored-strata`](qwen4-35b-a3b-uncensored-strata.md). Se borraron el manifiesto, los lanzadores,
> el proyector F16 y el runtime `b12974-cuda13.5`; el GGUF sigue en `models/qwen4-35b-a3b-uncensored/` para Strata.
> Ficha histórica ([changelog](../../changelog/2026-12-04-qwen4-llamacpp-removal.md)).

- Publicador: `AtomicChat` (Hugging Face), versión sin censura (abliteration con un LoRA a escala 1,1 fusionado
  en BF16, cuantizado con imatrix) de `Qwen/Qwen4-35B-A3B`
- Repositorio: `AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF`, revisión `cce70fd80f96eb3a075aac42c2774dedfa3434c6`
- Licencia: `apache-2.0`.
- Alias API: `qwen4-35b-a3b-uncensored`
- Arquitectura GGUF: `qwen4exp`, la misma que [Qwen4 35B A3B de Unsloth](qwen4-35b-a3b.md) (40 capas híbridas, 256
  expertos con 8 enrutados y 1 compartido, tabla engram, contexto nativo 1.048.576).
- Runtime: `b12974-cuda13.5`. La tarjeta usa llama.cpp `72a780e6`, el mismo commit.

## Artefactos

| Artefacto | Archivo | Tamaño | SHA-256 |
| --- | --- | ---: | --- |
| `AD-Q4_K_M` | `Qwen4-35B-A3B-Uncensored-AD-Q4_K_M.gguf` | 38.576.714.016 bytes | `a66521e2dc9cc02d31932a0b73144990fffbf4fd7f2d45a429086aa49a84dcb5` |
| Proyector F16 | `mmproj-Qwen4-35B-A3B-F16.gguf` | 899.283.104 bytes | `2cbab98319622627295d8bc182e79e504e5417c868633119fe1c0037561f1855` |

SHA-256 LFS de la API de Hugging Face en la revisión fijada. A diferencia de Unsloth, `AD-Q4_K_M` es un solo archivo
con la tabla engram dentro, así que los lanzadores no usan `--shard`. El proyector es el de la publicación base,
según la tarjeta. No se instalaron el LoRA ni otras cuantizaciones.

Según la tarjeta (sin verificar aquí): `AD-Q4_K_M` coincide con el BF16 original en el 90,5 % del primer token
(KLD medio 0,065); se negó en 3 de 20 peticiones dañinas en inglés y en 0 de 20 peticiones seguras de XSTest (el
BF16 original, 19/20 y 1/20). Las herramientas, el contexto largo y la visión no están probados por el autor.

## Perfiles

| Lanzador | Contexto | Batch/UBatch | Visión | Alias de perfil |
| --- | ---: | ---: | :---: | --- |
| `start-agentic-auto-131k-2048.cmd` | 131.072 | 2048/2048 | no | `qwen4-35b-a3b-uncensored-131k` |
| `start-agentic-auto-262k-2048.cmd` | 262.144 | 2048/2048 | no | `qwen4-35b-a3b-uncensored-262k` |
| `start-agentic-auto-vision-131k-1024.cmd` | 131.072 | 1024/1024 | sí | `qwen4-35b-a3b-uncensored-vision-131k` |
| `start-agentic-auto-vision-262k-1024.cmd` | 262.144 | 1024/1024 | sí | `qwen4-35b-a3b-uncensored-vision-262k` |

Copias de los lanzadores de `qwen4-35b-a3b` salvo modelo, proyector y alias: `--moe-cache-mib 4096`, batch 2048 en
texto y 1024 en visión, `--fit-target 1024` (2048 en visión), caché KV `q8_0`, muestreo de razonamiento de la
tarjeta de Qwen (`--temp 1.0 --top-p 0.95 --top-k 20 --min-p 0`), `--reasoning auto` y `--reasoning-budget -1`.
Son valores medidos con la cuantización de Unsloth, no con esta. Este GGUF pesa 2,4 GB más que el de Unsloth (shard
1 + tabla), así que `--fit` puede dejar más expertos en la CPU.

La plantilla es la de Qwen4, con una diferencia al renderizar el historial del asistente. Admite los mismos niveles
de `reasoning_effort` (`xhigh`, `high`, `low` y `off`), así que los clientes usan el mismo contrato que Unsloth
(`medium` envía `high`).

## Validación (2026-12-04)

- Descarga e integridad: los dos artefactos verificados (tamaño y SHA-256); `Test-ModelIntegrity.ps1` 2/2.
- `Test-Llm.ps1 -ConfigurationOnly -RequireInstalledFiles` sin filtros pasa.
- Sin arrancar, a petición del usuario: lo prueba él manualmente. Sin calibración bajo carga ni prueba funcional
  (razonamiento, herramientas, visión).

## Límites y no verificado

- Ningún perfil arrancado; velocidad y memoria desconocidas con este GGUF.
- Calidad de la abliteración y comportamiento de la visión con los pesos editados sin evaluar.
- Los perfiles escuchan en `0.0.0.0:8080` sin autenticación: solo red privada de confianza y un perfil a la vez.

## Dependencias

- `config/models/qwen4-35b-a3b-uncensored.psd1`
- `scripts/models/qwen4-35b-a3b-uncensored/*.cmd`
- `runtimes/llama.cpp/b12974-cuda13.5/`

## Related ADRs

- [ADR-0001: lanzadores autocontenidos](../../adr/ADR-0001-self-contained-model-launchers.md)
