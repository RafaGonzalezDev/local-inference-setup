# Modelos servidos por Strata

Subárbol propio para modelos servidos por [Strata](https://github.com/Niko1221/Strata), separado del catálogo de
llama.cpp. El alias de cada perfil es el `model_name` de su JSON; se registra en Pi, OpenCode y DSH como los del
resto del catálogo (desde el 2026-11-22).

| Pieza | Ruta |
| --- | --- |
| Catálogo y manifiestos | `strata/config/catalog.psd1`, `strata/config/models/<model-id>.psd1` |
| Pesos de Flash-Next (GGUF) | `models/qwen3.8-flash-next-gsq-rco/IQ3_XXS/` |
| Datos preparados de Flash-Next | `models/qwen3.8-flash-next-gsq-rco/strata-data/` (paquete `packs/iq3_xxs`, borrador `dflash2/`) |
| Pesos de Inkling | `models/inkling-2-mini-gsq-rco-iq3_s/` (GGUF, `dflash2.safetensors`, `Inkling-2-Mini-Vision-v2.strata`; tokenizador en `strata-data/`) |
| Pesos de Qwen4 (GGUF) | `models/qwen4-35b-a3b/` (shards de Unsloth, `mmproj-BF16.gguf`) y `models/qwen4-35b-a3b-uncensored/` (un solo GGUF de AtomicChat), los de sus antiguos perfiles de llama.cpp, retirados el 2026-12-04 |
| Datos preparados de Qwen4 | en cada carpeta de pesos: `trunk40.gguf` (la vista de 40 bloques sin el bloque MTP ni la tabla engram), `expert-profile-40x256.bin` y `strata-data/packs/<pack>` (con el tokenizador); el borrador `mtp-rt/` está solo en la de Unsloth y lo comparten ambos modelos |
| Runtime | `runtimes/strata/0.2.23/` (Terminal 0.1.70; `strata-engine` y `strata-inkling` 0.1.70 CUDA 13), el de los lanzadores sin sufijo de Flash-Next e Inkling; `runtimes/strata/0.2.26/` (Terminal 0.1.74; `strata-q4-lite` 0.1.74 CUDA 13), solo para Qwen4; `runtimes/strata/0.2.22/` de respaldo para Flash-Next (Terminal y motor 0.1.69 CUDA 13) |
| Lanzadores | `strata/scripts/models/<model-id>/start-<text\|vision>-<ctx>[-0.2.22].cmd` |
| Configuración del motor | `strata/scripts/models/<model-id>/<text\|vision>-<ctx>[-0.2.22].json` |
| Fichas | [qwen3.8-flash-next-gsq-rco](../docs/overview/models/qwen3.8-flash-next-gsq-rco.md), [inkling-2-mini-gsq-rco-iq3_s](../docs/overview/models/inkling-2-mini-gsq-rco-iq3_s.md), [qwen4-35b-a3b-strata](../docs/overview/models/qwen4-35b-a3b-strata.md), [qwen4-35b-a3b-uncensored-strata](../docs/overview/models/qwen4-35b-a3b-uncensored-strata.md) |

Se probaron y retiraron el Coder de ISTA-DASLab (ver su
[ficha](../docs/overview/models/qwen3.8-flash-next-gsq-rco-coder.md)) e Inkling 2 Mini en SQ-15 con 0.2.19 y en el
GGUF `UD-Q4_K_XL` de Unsloth con 0.2.20 y 0.2.21 (ver sus fichas, [SQ-15](../docs/overview/models/inkling-2-mini-sq-15.md) y
[UD-Q4_K_XL](../docs/overview/models/inkling-2-mini-ud-q4_k_xl.md)). Strata 0.2.21 se descartó el 2026-11-24 y 0.2.20
se borró el 2026-11-28, cuando el usuario midió 0.2.22 claramente por encima. Inkling vuelve con 0.2.23 en el GGUF
GSQ-RCO IQ3_S, que tiene kernels propios y el borrador DFlash 2.

## Instalación

Todo el estado de Strata (componentes, ajustes, configuraciones) queda en `runtimes/strata/<versión>/`:
`strata.cmd` redirige `LOCALAPPDATA`, `APPDATA`, `STRATA_DATA_DIR`, `STRATA_SETTINGS_FILE` y `STRATA_HOME`. No se
toca el `PATH` ni `%LOCALAPPDATA%\Strata` del usuario. Las descargas de GitHub necesitan acceso de red fuera del
sandbox. El instalador resuelve las rutas relativas desde su propia carpeta: pásale rutas absolutas.

```powershell
# Terminal (install.ps1 of the v0.2.23 release, checked against the release digests; identical to 0.2.20's and 0.2.22's)
$root = 'D:\LLM\runtimes\strata\0.2.23'
New-Item -ItemType Directory "$root\appdata\Local", "$root\appdata\Roaming", "$root\home" -Force
$env:LOCALAPPDATA = "$root\appdata\Local"; $env:APPDATA = "$root\appdata\Roaming"
$env:STRATA_DATA_DIR = "$root\appdata\Local\Strata"; $env:STRATA_SETTINGS_FILE = "$root\appdata\Roaming\Strata\settings.json"
$env:STRATA_HOME = "$root\home"; $env:STRATA_NO_PATH = '1'
$env:STRATA_FEED = 'https://github.com/Niko1221/Strata/releases/download/v0.2.23'
& .\downloads\strata-0.2.23\install.ps1
# strata.cmd: the wrapper below, pointing at terminal\0.1.70.
# The installer writes run configs into appdata\Local\Strata\install, which it does not create.
New-Item -ItemType Directory "$root\appdata\Local\Strata\install" -Force

# Main engine (strata-engine, used by Qwen)
& "$root\strata.cmd" update --yes --no-control --feed $env:STRATA_FEED

# Qwen3.8 Flash Next: weights and model preparation (the pack and DFlash2 drafter from 0.2.18 are reused unchanged)
.\scripts\setup\Download-Model.ps1 -Model qwen3.8-flash-next-gsq-rco -RootDirectory .\strata
& "$root\strata.cmd" install --family qwen --model IQ3_XXS --gguf-dir D:\LLM\models\qwen3.8-flash-next-gsq-rco\IQ3_XXS `
  --data-dir D:\LLM\models\qwen3.8-flash-next-gsq-rco\strata-data --context 131072 --vision no --host 0.0.0.0 --port 8080 `
  --no-browser --drafter dflash2 --yes --no-start

# Inkling 2 Mini GSQ-RCO IQ3_S: weights, then the strata-inkling component and the tokenizer (one run per context and vision choice)
.\scripts\setup\Download-Model.ps1 -Model inkling-2-mini-gsq-rco-iq3_s -RootDirectory .\strata
$m = 'D:\LLM\models\inkling-2-mini-gsq-rco-iq3_s'
& "$root\strata.cmd" install --family inkling-2-mini --model GSQ-RCO-IQ3_S --gguf-dir $m --data-dir "$m\strata-data" `
  --context 131072 --vision yes --host 0.0.0.0 --port 8080 --no-browser --yes --no-start

.\scripts\common\Test-ModelIntegrity.ps1 -RootDirectory .\strata
```

Qwen4 usa su propio runtime, `runtimes/strata/0.2.26/`, instalado igual que el anterior: `install.ps1` de la release
v0.2.26 (idéntico al de 0.2.23) y `strata.cmd` apuntando a `terminal\0.1.74`. La instalación del modelo trae el
componente `strata-q4-lite`:

```powershell
$root = 'D:\LLM\runtimes\strata\0.2.26'   # installed like 0.2.23 above, with the v0.2.26 feed

# Qwen4 UD-Q4_K_XL (Unsloth): both shards and mmproj-BF16.gguf (the shards were the former llama.cpp model's)
.\scripts\setup\Download-Model.ps1 -Model qwen4-35b-a3b-strata -RootDirectory .\strata
$m = 'D:\LLM\models\qwen4-35b-a3b'
# 0.2.26 refuses its own MTP build step from the installer (its guard rejects `python -I`), so the drafter is built
# first by hand with the same tools and arguments; `strata install` then finds mtp-rt\dense.bin and skips the step.
$t = "$root\appdata\Local\Strata\terminal\0.1.74"; $py = "$t\python\python.exe"
$repo = 'https://huggingface.co/Qwen/Qwen4-35B-A3B/resolve/849378c8db0d4537b7c6731738147378729d8920/'
& $py -I -B "$t\tools\mtp_fetch.py" fetch --out "$m\mtp-bf16" --repo $repo
& $py -I -B "$t\tools\mtp_pack.py" --src "$m\mtp-bf16" --experts q8_0 --out "$m\mtp-bf16\mtp-q8_0.gguf"
& $py -I -B "$t\tools\mtp_rt.py" --gguf "$m\mtp-bf16\mtp-q8_0.gguf" --out "$m\mtp-rt"
Remove-Item "$m\mtp-bf16" -Recurse   # temporary, as the installer does
& "$root\strata.cmd" install --family qwen4-35b-a3b --model UD-Q4_K_XL --gguf-dir $m --data-dir "$m\strata-data" `
  --context 131072 --vision yes --host 0.0.0.0 --port 8080 --no-browser --yes --no-start

# Qwen4 Uncensored Q4_K_M (AtomicChat): the installer takes only Unsloth's files, so the recipe of
# docs/QWEN4_35B.md is run by hand; the expert profile is the uniform one the install above wrote.
$u = 'D:\LLM\models\qwen4-35b-a3b-uncensored'
& $py -I -B "$t\tools\qwen4_split_gguf.py" --gguf "$u\Qwen4-35B-A3B-Uncensored-AD-Q4_K_M.gguf" --out "$u\trunk40.gguf"
& $py -I -B "$t\tools\iq_pack.py" --gguf "$u\trunk40.gguf" --out "$u\strata-data\packs\qwen4-35b-a3b-uncensored-q4_k_m" --compat-bf16
Copy-Item "$m\expert-profile-40x256.bin" "$u\expert-profile-40x256.bin"
```

`strata.cmd` (en `runtimes/strata/0.2.23/` y `0.2.26/`, sin versionar; cambia solo la versión del Terminal):

```bat
@echo off
rem Runs the Strata Terminal with all of its state (components, run configs, settings, logs) kept inside this folder.
setlocal
set "STRATA_ROOT=%~dp0"
set "STRATA_ROOT=%STRATA_ROOT:~0,-1%"
set "LOCALAPPDATA=%STRATA_ROOT%\appdata\Local"
set "APPDATA=%STRATA_ROOT%\appdata\Roaming"
set "STRATA_DATA_DIR=%STRATA_ROOT%\appdata\Local\Strata"
set "STRATA_SETTINGS_FILE=%STRATA_ROOT%\appdata\Roaming\Strata\settings.json"
set "STRATA_HOME=%STRATA_ROOT%\home"
call "%STRATA_ROOT%\appdata\Local\Strata\terminal\0.1.70\bin\strata.cmd" %*
exit /b %ERRORLEVEL%
```

Los JSON de Flash-Next son copias de `install\strata-iq3_xxs.json` con `model_name` y `log` cambiados, más
`--vram-reserve-mib 1536` en `args` y, en los de 200K y 262K, `--max-context 204800` o `262144`. Los de Inkling son
copias de `install\strata-inkling-2-mini-gsq-rco-iq3_s.json`, escrito por `strata install` para cada contexto y
elección de visión, con `model_name` y `log` cambiados y `"drafting": "dflash2"` (ver la ficha). El servidor lee
`args`, no `args_written`: un cambio de contexto va en ambos, junto con `model_name` y `log`.

Los JSON de Qwen4 los genera [make-qwen4-profiles.py](scripts/make-qwen4-profiles.py) a partir de
`install\strata-qwen4-35b-a3b-ud-q4_k_xl.json`: cambian el contexto, la visión, `log` y `aliases`, y los del
uncensored, además, el pack, la vista y la tabla engram (`--ple-gguf` apunta al propio GGUF). Su `model_name` sigue
siendo `qwen4-35b-a3b-ud-q4_k_xl` en los ocho: el servidor deduce de él la build y, con otro nombre, apaga el MTP y la
visión. Por eso el alias de cada perfil para los clientes va en `aliases`, no en `model_name`; `/v1/models` lista ambos.

## Uso

```powershell
.\strata\scripts\models\qwen3.8-flash-next-gsq-rco\start-text-131k.cmd
.\strata\scripts\models\inkling-2-mini-gsq-rco-iq3_s\start-text-262k.cmd
.\strata\scripts\models\inkling-2-mini-gsq-rco-iq3_s\start-vision-262k.cmd
.\strata\scripts\models\qwen4-35b-a3b-strata\start-text-131k.cmd
.\strata\scripts\models\qwen4-35b-a3b-uncensored-strata\start-vision-262k.cmd
```

Cada modelo de Qwen4 tiene `start-text-131k`, `-262k`, `-512k` y `-1m`, y `start-vision-131k`, `-262k`, `-512k` y
`-1m`. Todos leen la tabla engram desde el SSD (`--ple-io direct`); sin ese flag, Strata la carga en RAM si cabe
(10,7 GiB). Todos reservan además `--vram-reserve-mib 1024` (decisión del usuario; Strata sugiere 1216 y Flash-Next
usa 1536) en lugar de los 512 de Strata: con 100 MiB libres, Windows pasó memoria de la GPU a la RAM y la lectura del
prompt cayó de unos 4.500 a 749 tok/s.

Para volver a 0.2.22 con Flash-Next, detén el servidor y usa `start-text-131k-0.2.22.cmd`,
`start-text-200k-0.2.22.cmd` o `start-text-262k-0.2.22.cmd` en la misma carpeta. Conservan los alias y el puerto;
no hay que cambiar de modelo en los clientes. Sus logs llevan el sufijo `-0.2.22.log`. Inkling solo tiene
lanzadores de 0.2.23: el motor de 0.2.22 rechaza los archivos nuevos.

Escucha en `0.0.0.0:8080` (API OpenAI y Anthropic en `/v1`), sin autenticación, como los perfiles de llama.cpp: solo
red privada y uno a la vez en ese puerto. Parada con `Ctrl+C`. `Test-Llm.ps1` no cubre este subárbol. El log del
servidor va a `logs/strata/`. Para comprobar la configuración sin cargar el modelo:

```powershell
& .\runtimes\strata\0.2.23\strata.cmd serve --profile .\strata\scripts\models\qwen3.8-flash-next-gsq-rco\text-131k.json --host 0.0.0.0 --port 8080 --plan
```

Con Inkling, `--plan` no consulta el motor: muestra `--draft dflash2` sin `--draft-beam 1 --draft-adapt` y avisa de
que el motor «no lee imágenes». Al arrancar, el servidor pregunta con `--info` (`images=1 spec_opts=1`) y pasa ambos.
Los perfiles de Qwen4 se comprueban con `runtimes\strata\0.2.26\strata.cmd`; su plan muestra ya `--mtp`, `--spec 3` y,
en los de visión, `--vision`.
