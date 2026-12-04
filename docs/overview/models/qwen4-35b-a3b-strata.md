# Qwen4 35B A3B UD-Q4_K_XL on Strata (`qwen4-35b-a3b-strata`)

Unsloth's `UD-Q4_K_XL` GGUF of Qwen4-35B-A3B served by [Strata](../../../strata/README.md) 0.2.26 and its
`strata-q4-lite` engine, the official GGUF build of that release. The weights are the ones the llama.cpp model
[`qwen4-35b-a3b`](qwen4-35b-a3b.md) used until its removal on 2026-12-04: Strata pins the same repository, revision
and SHA-256.

## Source

- Repository: [unsloth/Qwen4-35B-A3B-GGUF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF), revision
  `85a51187d937d87d799be9a10fa30732ee31432c` (`GGUF_REVISION` in Strata's `strata_control/qwen4_family.py`).
- Manifest: [qwen4-35b-a3b-strata.psd1](../../../strata/config/models/qwen4-35b-a3b-strata.psd1). Both shards and
  `mmproj-BF16.gguf` (902,822,144 bytes, `db3ccef7…a70e`), the projector Strata's picture reader takes. The F16
  projector of the former llama.cpp profiles was deleted with them.
- Runtime: `runtimes/strata/0.2.26/` (Terminal 0.1.74, `strata-q4-lite` 0.1.74 for Windows and CUDA 13). It is kept
  apart from 0.2.23, which Flash-Next and Inkling still use.

## Prepared files

`strata install` writes these next to the weights in `models/qwen4-35b-a3b/`:

- `trunk40.gguf` (24.1 GB): the 40 trunk layers, without the MTP block and the engram table, with llama.cpp's fused
  tensors split.
- `strata-data/packs/qwen4-35b-a3b-ud-q4_k_xl/`: the engine's pack and the tokenizer.
- `expert-profile-40x256.bin`: the uniform expert profile.
- `mtp-rt/` (923 MiB): the MTP drafter, built from the `mtp.*` tensors of `Qwen/Qwen4-35B-A3B` at revision
  `849378c8`.

In 0.2.26 the installer refuses its own drafter step (`the desktop app's installer only runs its bundled preparation
tools; ... python.exe -I`). Its guard expects the tool path as the second argument, and the MTP chain passes `-I`
there. The drafter was built by hand with the same three tools and arguments, and `strata install` was then run again
(see the [Strata README](../../../strata/README.md#instalación)).

## Profiles

| Launcher | Alias (`aliases`) | Context | Pictures |
| --- | --- | --- | --- |
| `start-text-131k.cmd` | `qwen4-35b-a3b-strata-131k` | 131072 | no |
| `start-text-262k.cmd` | `qwen4-35b-a3b-strata-262k` | 262144 | no |
| `start-vision-131k.cmd` | `qwen4-35b-a3b-strata-vision-131k` | 131072 | yes, on the CPU |
| `start-vision-262k.cmd` | `qwen4-35b-a3b-strata-vision-262k` | 262144 | yes, on the CPU |
| `start-text-512k.cmd` | `qwen4-35b-a3b-strata-512k` | 524288 | no |
| `start-vision-512k.cmd` | `qwen4-35b-a3b-strata-vision-512k` | 524288 | yes, on the CPU |
| `start-text-1m.cmd` | `qwen4-35b-a3b-strata-1m` | 1048576 (native) | no |
| `start-vision-1m.cmd` | `qwen4-35b-a3b-strata-vision-1m` | 1048576 (native) | yes, on the CPU |

- **Engine flags.** These are the ones `strata install` wrote:
  - `--expert-cache auto --prefill 4096`;
  - `--vram-reserve-mib 1024` instead of Strata's 512 (2026-12-04).
    - **Why.** The expert cache fills the card, so the desktop could leave only 100 MiB free. Strata warns that
      Windows can then move GPU memory to RAM, and in one 512K request a 19K-token prompt was read at 749 tok/s
      instead of about 4,500, with 124 tok/s of decoding.
    - **History.** The profiles used 1536 for a few minutes, as Flash-Next does. The user then chose 1024, below the
      1216 that Strata suggests.
    - **Margin.** With 512, 554 to 680 MiB were free after loading, and the desktop later took up to about 560 MiB
      more. So 1024 leaves little room above the 1 GiB below which Windows can move memory.
    - **Cost.** About 250 fewer expert slots on the card than with 512 (estimated);
  - `--kv int8`, Strata's default. It is not the Q4 cache the user ruled out;
  - `--kv-resident 32768`, the value `kv_resident_args` gives for this card and RAM at every context. The rest of
    the context cache lives in pinned RAM: 1.3 GiB at 131K, 2.6 at 262K, 5.2 at 512K and 10.3 at 1M (`int8`);
  - `--ple-io direct`, added on 2026-12-04 at the user's request. It reads the engram table (10.7 GiB) from the SSD
    instead of RAM. Without it, Strata's residency policy loads the table into RAM when it fits, which the first
    262K run did: that process used about 40 GB of RAM. The speed cost of the direct reads is not measured.
- **MTP.** At start the server adds the drafter: `--mtp mtp-rt --spec 3 --spec-min-p 0.5` (`qwen4_mtp_mode: auto`).
- **`model_name`.** It is `qwen4-35b-a3b-ud-q4_k_xl` in every profile. The server reads the build from it, and with
  any other name it turns MTP and pictures off (checked with `--plan`). The profile's own name goes in `aliases`,
  which `/v1/models` lists and which requests are answered under.
- **Reasoning.**
  - Default `effort: high`. A request's `reasoning_effort` takes `off`, `low`, `high` or `xhigh`.
  - The server maps `medium` to `high` and `none` to `off`.
  - No thinking budget, here or in the clients (2026-12-04). Strata 0.2.26 applies a request's
    `thinking_budget_tokens`, and the clients used to send 1,024 to 12,288 tokens; the model card asks for up to
    262,144 tokens of reasoning and 131,072 of answer. Pi and OpenCode now send only the effort.
  - Without a budget, Strata ends the thinking early enough to leave the answer a quarter of `max_tokens`. The
    clients' output limits are therefore the real cap: 32,768 (131K), 65,536 (262K), 131,072 (512K) and 262,144 (1M),
    the same in Pi, OpenCode and DSH. They are a proposal (about a quarter of the context), not values from the card.
- **Pictures.** `strata-vision` reads `mmproj-BF16.gguf` on the CPU (8 threads, up to 300 tokens per picture). The
  release did not test pictures on NVIDIA.
- **Generator.** [make-qwen4-profiles.py](../../../strata/scripts/make-qwen4-profiles.py) writes the profiles from
  the run config of `strata install`.

## Validation

Done on 2026-12-04:

- `Test-ModelIntegrity.ps1 -RootDirectory .\strata`: 3 of 3 artifacts pass.
- `strata serve --plan` on the four profiles, without loading the model:
  - each exits 0 with no notes;
  - each plan has `--mtp` and the expected context;
  - `--vision` appears only in the vision profiles.
- Speeds from the user's sessions:
  - On 262K, with the table on the SSD, new prompts of 11K to 22K tokens were read at 4,416 to 4,758 tok/s.
  - Decoding ran at 150 to 240 tok/s, most often 180 to 220, and peaked at 271 tok/s on 512K (a 5,837-token answer
    with 79 % of the drafts accepted).
  - Decoding speed follows MTP acceptance and the length of the answer.
  - The uncensored model loaded and generated at 166 to 195 tok/s.
- The 1M profiles and the larger VRAM reserve (1536, then 1024) came later, also while a profile was running. They were checked only
  as JSON and have not been started. Strata's release checked 1M with `UD-Q4_K_XL` only on 32 GB and 96 GB cards.
- The 512K profiles and `--ple-io direct` came later, while a profile was running. To avoid touching it, their run
  configs were only checked as JSON, and the flag was found in the engine binary (`--ple-io direct|mmap|ram`); there
  is no `--plan` run for them.
- First run of `start-text-262k.cmd` by the user, before `--ple-io direct`:
  - an 11,270-token prompt read at 4,709 tok/s, and 456 tokens generated at 155.8 tok/s;
  - MTP accepted 170 of 238 drafts, and the expert cache hit rate was 93.7 %;
  - only 376 MiB of VRAM were left free. Strata suggests `--vram-reserve-mib 1216` if decoding slows down; the
    profiles now use 1024.

Not done, at the user's request: no profile was started. Load, VRAM, speed, MTP acceptance, pictures and tool calls
are not measured. Strata's own setup warns that this build wants about 22 GB of VRAM and 64 GB of RAM. On this
16 GB card part of the experts are read from RAM.
