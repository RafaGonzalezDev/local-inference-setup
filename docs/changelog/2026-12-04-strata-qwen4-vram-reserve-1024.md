## 2026-12-04 - Qwen4 on Strata: VRAM reserve of 1024 MiB

**What**: All 16 Qwen4 Strata profiles pass `--vram-reserve-mib 1024`, down from the 1536 set earlier the same day.
Strata's own default is 512.

**Where**:

- `strata/scripts/make-qwen4-profiles.py`.
- The run configs in `strata/scripts/models/qwen4-35b-a3b-strata/` and
  `strata/scripts/models/qwen4-35b-a3b-uncensored-strata/`.
- `strata/README.md` and the cards [qwen4-35b-a3b-strata](../overview/models/qwen4-35b-a3b-strata.md) and
  [qwen4-35b-a3b-uncensored-strata](../overview/models/qwen4-35b-a3b-uncensored-strata.md).
- `README.md`, `AGENTS.md` and `handoff.md`.

**Why**: the user's choice, to keep more expert slots on the card. It is below the 1216 that Strata suggests, which
keeps 1 GiB free. With 512, 554 to 680 MiB were free after loading, and the desktop later took up to about 560 MiB
more. So 1024 leaves little room above the 1 GiB below which Windows can move GPU memory to RAM. The reason for
raising the reserve at all is in [the 1M entry](2026-12-04-strata-qwen4-1m-vram-reserve.md).

Not run. The run configs were checked as JSON only.
