# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Setup

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -U pip
pip install -e ".[data]"    # data prep only
pip install -e ".[train]"   # adds LlamaFactory, torch, transformers
pip install -e ".[eval]"    # adds lm-eval, torch, transformers
pip install -e ".[retrieval]"  # optional BEIR benchmark
```

Use Python 3.10–3.12. Python 3.13+ breaks `lm-eval` and `torch` installs.

## Common Commands

```bash
make dry-run               # Validate recipe + print pipeline plan (no downloads)
make prepare               # Download HF datasets → artifacts/data/ + artifacts/data_manifest.json
make quality               # Data QA report (run after prepare)
make findings              # Regenerate docs/MEASURED_FINDINGS.md + docs/figures/data_qa_overview.svg
make sft                   # LlamaFactory SFT training
make dpo                   # LlamaFactory DPO training
make eval                  # lm_eval on tasks in configs/eval/lm_eval_tasks.txt
make experiments-render    # Regenerate docs/ABLATION_REGISTRY.md from experiments/registry.yaml
make lint                  # ruff check tools/
make check                 # lint + dry-run --strict
```

Run a specific tool directly:
```bash
python3 tools/dry_run.py --recipe recipes/default.yaml --strict
python3 tools/data_quality_report.py --root .
python3 tools/compare_eval_runs.py results/eval_runs/*.json
MODEL_PATH=Qwen/Qwen2.5-1.5B ./scripts/eval/benchmarks.sh
```

## Architecture

The pipeline has four stages orchestrated by shell scripts and Python tools:

**1. Data plane** (`scripts/data/`, `tools/prepare_data.py`)
- `recipes/default.yaml` defines HF dataset sources (SFT: `tatsu-lab/alpaca`, DPO: `HuggingFaceH4/ultrafeedback_binarized`), filters, and row caps.
- `prepare_data.py` downloads datasets, applies `min_chars`/`max_chars` filters, exports `artifacts/data/sft.jsonl` + `artifacts/data/dpo.jsonl`, and writes `artifacts/data/dataset_info.json` (LlamaFactory format) + `artifacts/data_manifest.json` (SHA-256, resolved HF SHAs, environment metadata).
- DPO rows are flattened from conversation format to `{instruction, input, chosen, rejected}`.

**2. Training** (`scripts/train/`, `configs/train/`)
- Training configs are LlamaFactory YAML files in `configs/train/`. The defaults target `Qwen/Qwen2.5-1.5B` with LoRA rank 8.
- SFT reads `artifacts/data/sft.jsonl` via `dataset: repro_sft`; DPO reads `dpo.jsonl` via `dataset: repro_dpo` — both resolved through `artifacts/data/dataset_info.json`.
- Checkpoints land in `artifacts/checkpoints/`.
- CPT smoke path (`stage: pt`) uses a separate recipe (`recipes/cpt_smoke.yaml`) and config; see `docs/CPT_AND_PRETRAIN.md` before claiming production CPT results.

**3. Evaluation** (`scripts/eval/`, `configs/eval/lm_eval_tasks.txt`)
- `benchmarks.sh` runs `lm_eval` on the fixed task list (arc_easy, arc_challenge, hellaswag, winogrande, piqa, boolq, copa).
- Raw JSON goes to `results/eval_runs/`; `tools/summarize_lm_eval.py` writes `artifacts/eval/SUMMARY.md`.
- `tools/compare_eval_runs.py` diffs multiple JSON files into a Markdown table.
- CI runs `lm_eval` on `gpt2` only (harness health check — not a 7B claim).

**4. Tools** (`tools/`)
- All tools are importable Python modules with a `cli()` entry point wired in `pyproject.toml` as `repro-*` console scripts.
- `data_quality_report.py` — dup proxies, length tails, DPO pair diagnostics.
- `render_measured_findings.py` + `plot_qa_figure.py` — regenerate committed docs/figures.
- `experiments_render.py` — renders `experiments/registry.yaml` → `docs/ABLATION_REGISTRY.md`.
- `synth_preference_demo.py` — synthetic DPO JSONL for controlled tests.

## Key Files

| File | Role |
|------|------|
| `recipes/default.yaml` | Source of truth for data sources, filters, caps — edit here to change datasets |
| `configs/train/llamafactory_qwen25_15b_lora_{sft,dpo,cpt_smoke}.yaml` | LlamaFactory training configs |
| `configs/eval/lm_eval_tasks.txt` | Fixed eval regression tasks — do not change without updating docs |
| `experiments/registry.yaml` | Pre-registered ablation grid (rendered to `docs/ABLATION_REGISTRY.md`) |
| `artifacts/data_manifest.json` | Reproducibility record: HF SHAs, row counts, JSONL SHA-256, environment |

## Reproducibility Conventions

- To freeze a release: set `sources.*.revision` in the recipe to the SHA recorded in `artifacts/data_manifest.json`.
- `artifacts/data_manifest.json` is the authoritative record of what data was used.
- Benchmark deltas require GPU-run checkpoints; commit results to `docs/BENCHMARK_TABLE.md` — the repo does not ship hardcoded scores.
- The linter is `ruff` (line length 100, target Python 3.10); run `make lint` before committing tool changes.
