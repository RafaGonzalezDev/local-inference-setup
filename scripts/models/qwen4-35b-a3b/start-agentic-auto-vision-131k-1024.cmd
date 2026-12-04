@echo off
setlocal
for %%I in ("%~dp0..\..\..") do set "LLM_ROOT=%%~fI"

rem Automatic device placement vision profile; --fit does not account for the projector, so the margin is wider.
set "SERVER=%LLM_ROOT%\runtimes\llama.cpp\b12974-cuda13.5\llama-server.exe"

rem Model; the quant is split in two and shard 2 holds only the n-gram (engram) table, so it is named explicitly.
set "MODEL_ARGS=--model "%LLM_ROOT%\models\qwen4-35b-a3b\Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf" --shard "%LLM_ROOT%\models\qwen4-35b-a3b\Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf""

rem Context and performance; no --override-tensor: any user override makes --fit abort. --moe-cache-mib keeps the most used CPU experts on the GPU; --fit accounts for it (4096 measured best at 262K; inherited here, not measured at 131K). Batch stays 1024: with the projector, 2048 makes --fit move whole layers to the CPU (30 vs 56 tok/s).
set "PERFORMANCE_ARGS=--gpu-layers auto --ctx-size 131072 --parallel 1 --cache-ram 8192 --flash-attn on --split-mode none --fit on --fit-target 2048 --threads 6 --threads-batch 6 --batch-size 1024 --ubatch-size 1024 --moe-cache-mib 4096 --jinja"

rem Network and API identity; the second alias is the profile ID this launcher serves to clients.
set "NETWORK_ARGS=--host 0.0.0.0 --port 8080 --alias qwen4-35b-a3b,qwen4-35b-a3b-vision-131k"

rem Reasoning; reasoning_effort accepts none, low, high (default) and xhigh; the server rejects medium with HTTP 400.
set "REASONING_ARGS=--reasoning auto"

rem Sampling; Qwen4 card, thinking mode
set "SAMPLING_ARGS=--temp 1.0 --top-p 0.95 --top-k 20 --min-p 0 --presence-penalty 0 --repeat-penalty 1"

rem Runtime, cache, logging, and reasoning budget; no budget because reasoning_effort already sizes the thinking.
set "RUNTIME_ARGS=--log-verbosity 3 --no-log-timestamps --no-log-prefix --load-mode none --cache-type-k q8_0 --cache-type-v q8_0 --reasoning-budget -1"

rem Vision
set "VISION_ARGS=--mmproj "%LLM_ROOT%\models\qwen4-35b-a3b\mmproj-F16.gguf" --image-min-tokens 2048"

rem MTP speculative decoding
set "MTP_ARGS="

"%SERVER%" ^
  %MODEL_ARGS% ^
  %PERFORMANCE_ARGS% ^
  %NETWORK_ARGS% ^
  %REASONING_ARGS% ^
  %SAMPLING_ARGS% ^
  %RUNTIME_ARGS% ^
  %VISION_ARGS% ^
  %MTP_ARGS%
set "EXIT_CODE=%ERRORLEVEL%"
endlocal & exit /b %EXIT_CODE%
