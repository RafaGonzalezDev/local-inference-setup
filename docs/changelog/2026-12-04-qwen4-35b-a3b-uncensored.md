# 2026-12-04 - Alta de Qwen4 35B A3B Uncensored (AtomicChat)

**Qué**: Alta de `qwen4-35b-a3b-uncensored` (`AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF`, `AD-Q4_K_M`, revisión
`cce70fd80f96eb3a075aac42c2774dedfa3434c6`) con su proyector `mmproj-Qwen4-35B-A3B-F16.gguf` y cuatro perfiles:
texto y visión a 131K y 262K (alias `qwen4-35b-a3b-uncensored-{131k,262k,vision-131k,vision-262k}`), sobre
`b12974-cuda13.5`. El catálogo pasa a 19 modelos y 60 perfiles; los clientes, a 46 alias.

**Por qué**: Lo pidió el usuario, como versión sin censura de `qwen4-35b-a3b`. Los lanzadores copian los de Unsloth
(caché de expertos de 4096 MiB, batch 2048 en texto y 1024 en visión) salvo modelo, proyector y alias; esos valores se
midieron con la cuantización de Unsloth. Sin arrancar, a petición del usuario: lo prueba él.

**Dónde**: `config/catalog.psd1`, `config/models/qwen4-35b-a3b-uncensored.psd1`,
`scripts/models/qwen4-35b-a3b-uncensored/`, `README.md`, `AGENTS.md`, `handoff.md` y
`docs/overview/models/qwen4-35b-a3b-uncensored.md`. Clientes: DSH (repositorio y configuración global), los dos
`opencode.json`, Pi y los clientes activos de WSL, con el mismo contrato de razonamiento que `qwen4-35b-a3b`.

## Validación

- `Test-Llm.ps1 -ConfigurationOnly` sin filtros: 60/60.
- Descarga en curso al cerrar el cambio (Hugging Face la limitó a 1–5 MB/s pasado el 70 %). `Download-Model.ps1`
  comprueba tamaño y SHA-256 antes de instalar y reanuda el `.partial`; pendiente `Test-ModelIntegrity.ps1` y
  `Test-Llm.ps1 -ConfigurationOnly -RequireInstalledFiles` cuando termine.
- Pendiente: arranque, calibración y prueba funcional de los cuatro perfiles (las hará el usuario).
