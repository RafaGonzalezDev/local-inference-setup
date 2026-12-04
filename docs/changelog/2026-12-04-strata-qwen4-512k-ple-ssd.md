## 2026-12-04 - Qwen4 on Strata: 512K profiles and the engram table on the SSD

**What**:

- Added text and vision profiles at 512K (524288 tokens) to `qwen4-35b-a3b-strata` and
  `qwen4-35b-a3b-uncensored-strata`, with the aliases `<model-id>-512k` and `<model-id>-vision-512k`. Each model now
  has six profiles.
- All twelve run configs pass `--ple-io direct`, so the engine reads the engram table from the SSD.
- `--kv-resident` stays at 32768, the value Strata's `kv_resident_args` gives at 512K too.
- The client catalogs list 58 aliases.

**Where**:

- `strata/scripts/make-qwen4-profiles.py`.
- `strata/scripts/models/qwen4-35b-a3b-strata/` and `strata/scripts/models/qwen4-35b-a3b-uncensored-strata/`.
- `strata/README.md` and the cards [qwen4-35b-a3b-strata](../overview/models/qwen4-35b-a3b-strata.md) and
  [qwen4-35b-a3b-uncensored-strata](../overview/models/qwen4-35b-a3b-uncensored-strata.md).
- `README.md`, `AGENTS.md` and `handoff.md`.

**Why**: the user asked for both changes after the first 262K run.

- **Engram table.** Strata's residency policy had loaded the 10.7 GiB table into RAM, and the process used about
  40 GB of RAM (51 of 61.6 GB in the system). Strata's own setup plans about 32 GiB of RAM at 512K and about 38 GiB at
  1M with the table in RAM. 1M stays out: its context cache alone needs about 10.3 GiB of pinned RAM.

Not checked:

- **Plans.** A profile was running, so no `strata serve --plan` was run for these profiles. The run configs were
  checked as JSON, and the flag was found in the engine binary.
- **Load and speed.** The cost of the SSD reads and the load at 512K are not measured.
