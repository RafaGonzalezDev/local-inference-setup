# Qwen4 35B A3B Uncensored Q4_K_M on Strata (`qwen4-35b-a3b-uncensored-strata`)

AtomicChat's abliterated `AD-Q4_K_M` GGUF of Qwen4-35B-A3B on Strata 0.2.26 (`strata-q4-lite`). It is the same file
the llama.cpp model [`qwen4-35b-a3b-uncensored`](qwen4-35b-a3b-uncensored.md) used until its removal on 2026-12-04. Strata's installer does not take
it: it recognises only Unsloth's quants by name, and only `.strata` files as custom builds. So the file is prepared
by hand with the recipe of Strata's `docs/QWEN4_35B.md`, the same one a community report ran with ggml-org's
single-file `Q4_K_M` on an RTX 2080 Ti. The rest follows [`qwen4-35b-a3b-strata`](qwen4-35b-a3b-strata.md).

## Why it fits the engine

Read from the GGUF header on 2026-12-04:

- **Same layout as Unsloth's file.** Architecture `qwen4exp`, 41 blocks with the MTP block `blk.40`, and the same
  hyperparameters.
- **Expert types.** Q4_K, Q5_K and Q6_K, as in Unsloth's file.
- **Engram table.** The file holds it too (`per_layer_token_embd`, Q5_0, as in ggml-org's `Q4_K_M`). The engine reads
  it with `--ple-gguf` pointing at the file itself.
- **Tokenizer.**
  - Vocabulary, merges and token types are byte-identical to Unsloth's.
  - Only the chat template differs. The difference marks earlier assistant turns for training; the rendered text is
    the same.
- **Projector.** The tensors of this publication's F16 projector match Unsloth's F16 byte for byte. The vision
  profiles therefore read Unsloth's `mmproj-BF16.gguf` from `models/qwen4-35b-a3b/`, and nothing is downloaded for
  this model.

## Prepared files

In `models/qwen4-35b-a3b-uncensored/`:

- `trunk40.gguf` (23.6 GB): from `qwen4_split_gguf.py`, which cut the MTP block.
- `strata-data/packs/qwen4-35b-a3b-uncensored-q4_k_m/`: from `iq_pack.py --compat-bf16`, with 253 tensors served
  natively.
- `expert-profile-40x256.bin`: a copy of the uniform profile.

The MTP drafter is the one built for the Unsloth model (`models/qwen4-35b-a3b/mtp-rt`), from Qwen's base weights.
Speculative decoding checks every drafted token, so the drafter does not change the answers, but its acceptance on
the abliterated weights is not measured.

## Profiles

| Launcher | Alias (`aliases`) | Context | Pictures |
| --- | --- | --- | --- |
| `start-text-131k.cmd` | `qwen4-35b-a3b-uncensored-strata-131k` | 131072 | no |
| `start-text-262k.cmd` | `qwen4-35b-a3b-uncensored-strata-262k` | 262144 | no |
| `start-vision-131k.cmd` | `qwen4-35b-a3b-uncensored-strata-vision-131k` | 131072 | yes, on the CPU |
| `start-vision-262k.cmd` | `qwen4-35b-a3b-uncensored-strata-vision-262k` | 262144 | yes, on the CPU |
| `start-text-512k.cmd` | `qwen4-35b-a3b-uncensored-strata-512k` | 524288 | no |
| `start-vision-512k.cmd` | `qwen4-35b-a3b-uncensored-strata-vision-512k` | 524288 | yes, on the CPU |
| `start-text-1m.cmd` | `qwen4-35b-a3b-uncensored-strata-1m` | 1048576 (native) | no |
| `start-vision-1m.cmd` | `qwen4-35b-a3b-uncensored-strata-vision-1m` | 1048576 (native) | yes, on the CPU |

- **Engine flags and reasoning.** Same as the Unsloth profiles, including `--vram-reserve-mib 1024` and
  `--ple-io direct`. Here the table read
  from the SSD is the Q5_0 one inside the single GGUF.
- **`model_name`.** It is also `qwen4-35b-a3b-ud-q4_k_xl`, which the server needs to enable MTP and pictures. The
  file is run as Strata's GGUF build, which is what it is technically.

## Validation

Done on 2026-12-04:

- `Test-ModelIntegrity.ps1 -RootDirectory .\strata`: 1 of 1 artifact passes.
- `strata serve --plan` on the four profiles: each exits 0 with no notes, and each plan has `--mtp` and the expected
  context. The 512K profiles and `--ple-io direct` came later and were only checked as JSON (see the Unsloth card).

Not done, at the user's request: no profile was started.

Unverified:

- that the engine loads this file;
- whether the Q5_0 engram table and the extra Q8_0 tensors cost speed;
- MTP acceptance;
- pictures.
