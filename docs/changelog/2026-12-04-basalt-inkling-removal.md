# 2026-12-04 - Retirada de Basalt e Inkling 2 Mini

**Qué**:

- Basalt: se borran el subárbol `basalt/` (catálogo, manifiesto, lanzador `start-text-262k.cmd` y su JSON), el runtime
  `runtimes/basalt/0.5.7/`, el instalador `downloads/basalt-0.5.7/` y los pesos `models/inkling-2-mini-nvfp4-mx8/`.
- Strata: se borran `inkling-2-mini-gsq-rco-iq3_s` (entrada del catálogo de `strata/`, manifiesto, cuatro lanzadores con sus
  JSON y pesos `models/inkling-2-mini-gsq-rco-iq3_s/`), el componente `strata-inkling`
  (`runtimes/strata/0.2.23/appdata/Local/Strata/components/shapes/inkling2/`) y sus configuraciones de instalación. El
  `data_dir` de los ajustes de Strata 0.2.23 apuntaba a la carpeta de Inkling y pasa a la de Flash-Next.
- En total, 11 rutas y 31,8 GB.
- Los alias `inkling-2-mini-nvfp4-mx8-262k` e `inkling-2-mini-gsq-rco-iq3_s-{131k,262k,vision-131k,vision-262k}` salen de
  Pi, OpenCode (los dos perfiles), DSH (repositorio y global), el espejo y los clientes de WSL. Los clientes listan 33 alias.
- `AGENTS.md` deja de describir Basalt, y el espejo de `local-inference-setup` deja de incluir `basalt/`.

**Por qué**: Decisión del usuario: Inkling ya no se usa, y Basalt solo servía Inkling.

**Se conserva**: las fichas (históricas, con nota de retirada), los changelogs y los logs. Strata 0.2.23 y 0.2.22 siguen para
Qwen3.8 Flash Next, y 0.2.26 para Qwen4.

**Dónde**: `basalt/`, `strata/`, `runtimes/`, `models/`, `downloads/`, `README.md`, `AGENTS.md`, `handoff.md` y las fichas
de Inkling.

## Validación

- `Test-ModelIntegrity.ps1 -RootDirectory .\strata`: artefactos de Flash-Next y Qwen4.
- Paridad de alias: 33 servidos y 33 en Pi, en los dos perfiles de OpenCode y en DSH (repositorio y global). En WSL, Pi y
  OpenCode tienen los mismos 33, y `model.json` no tenía entradas de Inkling.
- En el `models.json` de Pi, tres entradas de Inkling estaban unidas en una línea (`},        {`); se separaron antes de
  quitarlas.
