"""Write the Strata 0.2.26 Qwen4 profiles (launcher .cmd + run config .json) for both GGUFs.

Based on the run config `strata install` wrote for UD-Q4_K_XL (appdata/Local/Strata/install/strata-qwen4-35b-a3b-ud-q4_k_xl.json);
the uncensored GGUF follows the manual recipe of docs/QWEN4_35B.md with the same engine flags.
"""
import json
from pathlib import Path

ROOT = Path(r"D:\LLM")
STRATA = ROOT / "runtimes" / "strata" / "0.2.26"
TERMINAL = STRATA / "appdata" / "Local" / "Strata" / "terminal" / "0.1.74"
ENGINE = STRATA / "appdata" / "Local" / "Strata" / "components" / "shapes" / "q4_lite" / "engine" / "0.1.74-windows-x86_64-cuda-cuda13"
UNSLOTH = ROOT / "models" / "qwen4-35b-a3b"
UNCENSORED = ROOT / "models" / "qwen4-35b-a3b-uncensored"

MODELS = {
    "qwen4-35b-a3b-strata": {
        "dir": UNSLOTH,
        "pack": UNSLOTH / "strata-data" / "packs" / "qwen4-35b-a3b-ud-q4_k_xl",
        "ple": UNSLOTH / "Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf",
        "about": "Qwen4 35B A3B UD-Q4_K_XL (Unsloth GGUF), served by Strata's strata-q4-lite engine (official GGUF build).",
    },
    "qwen4-35b-a3b-uncensored-strata": {
        "dir": UNCENSORED,
        "pack": UNCENSORED / "strata-data" / "packs" / "qwen4-35b-a3b-uncensored-q4_k_m",
        "ple": UNCENSORED / "Qwen4-35B-A3B-Uncensored-AD-Q4_K_M.gguf",
        "about": "Qwen4 35B A3B Uncensored Q4_K_M (AtomicChat GGUF), served by Strata's strata-q4-lite engine (manual recipe of docs/QWEN4_35B.md).",
    },
}
# Shared by both models: the MTP drafter Strata builds from Qwen/Qwen4-35B-A3B (base weights) and the BF16 projector.
MTP_RT = UNSLOTH / "mtp-rt"
MMPROJ = UNSLOTH / "mmproj-BF16.gguf"
CONTEXTS = {"131k": 131072, "262k": 262144, "512k": 524288, "1m": 1048576}

LAUNCHER = r"""@echo off
setlocal
for %%I in ("%~dp0..\..\..\..") do set "LLM_ROOT=%%~fI"

rem {about}
rem {mode_line}
rem Reasoning follows each request's reasoning_effort (off, low, high or xhigh; medium is read as high, none as off); the default is high.
rem The run config beside this file holds the engine arguments (model, context, K/V cache, MTP drafter); its paths are absolute under D:\LLM.
set "STRATA_ROOT=%LLM_ROOT%\runtimes\strata\0.2.26"
set "TERMINAL=%STRATA_ROOT%\appdata\Local\Strata\terminal\0.1.74"
set "PYTHON=%TERMINAL%\python\python.exe"
set "SERVER_SCRIPT=%TERMINAL%\serve\server.py"
set "ENGINE_CONFIG=%~dp0{config}"

rem Strata finds its engine component, settings and state through these folders; they stay inside its runtime folder.
set "LOCALAPPDATA=%STRATA_ROOT%\appdata\Local"
set "APPDATA=%STRATA_ROOT%\appdata\Roaming"
set "STRATA_DATA_DIR=%STRATA_ROOT%\appdata\Local\Strata"
set "STRATA_SETTINGS_FILE=%STRATA_ROOT%\appdata\Roaming\Strata\settings.json"
set "STRATA_HOME=%STRATA_ROOT%\home"

rem Network: same port and exposure as the llama.cpp profiles (private network only, no authentication)
set "NETWORK_ARGS=--host 0.0.0.0 --port 8080"

if not exist "%LLM_ROOT%\logs\strata" mkdir "%LLM_ROOT%\logs\strata"
pushd "%TERMINAL%"
"%PYTHON%" "%SERVER_SCRIPT%" --engine strata --config "%ENGINE_CONFIG%" %NETWORK_ARGS%
set "EXIT_CODE=%ERRORLEVEL%"
popd
endlocal & exit /b %EXIT_CODE%
"""


def engine_args(m, ctx, vision):
    trunk = str(m["dir"] / "trunk40.gguf")
    # --ple-io direct: the engram table is always read from the SSD (user's choice, 2026-12-04); by default the
    # residency policy loads its 10.7 GiB into RAM when it fits.
    args = ["--pack", str(m["pack"]), "--native", trunk, "--native-dense-gguf", trunk, "--ple-gguf", str(m["ple"]), "--ple-io", "direct",
            "--expert-profile", str(m["dir"] / "expert-profile-40x256.bin"), "--expert-cache", "auto", "--prefill", "4096",
            # 1536 instead of Strata's 512: with 100 MiB left free, Windows moved GPU memory to RAM and a 19K-token prompt
            # was read at 749 tok/s instead of about 4,500 (2026-12-04); the Flash-Next profiles use 1536 for the same reason.
            "--vram-reserve-mib", "1536", "--kv", "int8"]
    if vision:
        args.append("--vision")
    # --kv-resident 32768: qwen4_family.kv_resident_args(15.9 GB VRAM, 62 GB RAM, ctx, kv=int8) gives 32768 at 131K, 262K, 512K and 1M.
    return args + ["--spec", "2", "--max-context", str(ctx), "--kv-resident", "32768"]


def run_config(model_id, m, label, ctx, vision):
    name = f"{model_id}-{'vision-' if vision else ''}{label}"
    args = engine_args(m, ctx, vision)
    # model_name must stay the GGUF build's key: serve reads the build from it (qwen4_family.build_of_model_name) and turns
    # MTP and pictures off for any other name. The profile's own name is the alias the clients use (listed in /v1/models).
    cfg = {"exe": "component:strata-q4-lite", "args": args, "cwd": str(TERMINAL), "tokenizer": str(m["pack"] / "tokenizer"),
           "model_name": "qwen4-35b-a3b-ud-q4_k_xl", "aliases": [name], "arch": "qwen4exp_q4_lite", "log": str(ROOT / "logs" / "strata" / f"{name}.log"), "lib_dirs": [],
           "port": 8080, "drafting": "off", "effort": "high", "thinking": "on"}
    if vision:
        cfg["vision"] = {"exe": str(ENGINE / "strata-vision.exe"), "mmproj": str(MMPROJ), "model": str(m["dir"] / "trunk40.gguf"),
                         "gpu": False, "max_tokens": 300, "threads": 8}
    cfg.update({"qwen4_mtp": str(MTP_RT), "qwen4_mtp_mode": "auto", "qwen4_mtp_spec": 3, "parallel": 1, "gpu": 0, "gpus_asked": True,
                "host": "0.0.0.0", "open_browser": False, "shape_title": "Qwen Qwen4-35B-A3B", "args_written": args})
    return name, cfg


for model_id, m in MODELS.items():
    out = ROOT / "strata" / "scripts" / "models" / model_id
    out.mkdir(parents=True, exist_ok=True)
    for label, ctx in CONTEXTS.items():
        for vision in (False, True):
            kind = "vision" if vision else "text"
            name, cfg = run_config(model_id, m, label, ctx, vision)
            config = f"{kind}-{label}.json"
            (out / config).write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")
            mode = ("Text and pictures (mmproj-BF16.gguf, read on the CPU by strata-vision)" if vision else "Text only") + f", {ctx} tokens of context."
            text = LAUNCHER.format(about=m["about"], mode_line=mode, config=config)
            (out / f"start-{kind}-{label}.cmd").write_bytes(text.replace("\n", "\r\n").encode("ascii"))
            print(out / f"start-{kind}-{label}.cmd", name)
