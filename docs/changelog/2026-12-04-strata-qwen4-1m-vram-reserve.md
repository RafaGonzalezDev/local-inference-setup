## 2026-12-04 - Qwen4 on Strata: 1M profiles and a larger VRAM reserve

**What**:

- **Larger VRAM reserve.** All Qwen4 Strata profiles pass `--vram-reserve-mib 1536` instead of the 512 that
  `strata install` writes.
- **1M profiles.** Added text and vision profiles at the native 1M context (1048576 tokens) to
  `qwen4-35b-a3b-strata` and `qwen4-35b-a3b-uncensored-strata`. Their aliases are `<model-id>-1m` and
  `<model-id>-vision-1m`, and each model now has eight profiles.
  - `--kv-resident` stays at 32768, as `kv_resident_args` gives at 1M too.
  - The rest of the `int8` context cache, about 10.3 GiB, lives in pinned RAM.
- **Clients.** The client catalogs list 62 aliases.

**Where**:

- `strata/scripts/make-qwen4-profiles.py`.
- `strata/scripts/models/qwen4-35b-a3b-strata/` and `strata/scripts/models/qwen4-35b-a3b-uncensored-strata/`.
- `strata/README.md` and the cards [qwen4-35b-a3b-strata](../overview/models/qwen4-35b-a3b-strata.md) and
  [qwen4-35b-a3b-uncensored-strata](../overview/models/qwen4-35b-a3b-uncensored-strata.md).
- `README.md`, `AGENTS.md` and `handoff.md`.

**Why**:

- **The reserve.** The expert cache fills the card on purpose. In the user's 512K session, a request started with
  100 MiB of VRAM free. A 19,041-token prompt was then read at 749 tok/s, against 4,400 to 4,750 in every other
  session, and decoding fell to 124 tok/s. Strata's log warns that below 1 GiB free Windows can move GPU memory to RAM
  and suggests at least `--vram-reserve-mib 1216`. The Flash-Next profiles already use 1536.
  - The extra gigabyte costs about 500 expert slots on the card (estimated).
  - The table on the SSD was not the cause: the 262K session read prompts at 4,416 to 4,758 tok/s with it.
- **1M.** The user asked for it once the engram table moved to the SSD, which freed the RAM the 1M context cache
  needs.

Not checked:

- **Plans.** A profile was running, so no `strata serve --plan` was run for these profiles; they were checked as JSON.
- **1M on this machine.** Load and speed at 1M are not measured. Strata's release checked 1M with `UD-Q4_K_XL` only on
  32 GB and 96 GB cards.
