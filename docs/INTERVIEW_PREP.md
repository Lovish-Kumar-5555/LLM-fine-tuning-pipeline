# Interview Prep for `repro-llm-stack`

This document is a short briefing you can use to explain the project clearly in an interview.

## 30-second pitch

`repro-llm-stack` is a reproducible post-training pipeline for a small causal LM, centered on data manifesting, SFT, DPO, fixed regression evals, and optional serving with vLLM. The main value is not a new algorithm, but a system that makes data quality, preference construction, and benchmark comparisons auditable instead of ad hoc.

## One-minute version

The project wires together a full post-training workflow:

1. `scripts/data/prepare.sh` exports SFT and DPO data into versioned JSONL plus a manifest.
2. `tools/data_quality_report.py` measures duplicate proxies, length skew, repetition, and DPO pair diagnostics.
3. `scripts/train/sft.sh` and `scripts/train/dpo.sh` run LlamaFactory-based fine-tuning.
4. `scripts/eval/benchmarks.sh` evaluates against a frozen `lm-eval` task list.
5. `tools/compare_eval_runs.py` turns baseline vs SFT vs DPO outputs into a single comparison table.

The project is strongest as reproducible experimentation infrastructure and data governance, not as a claim that it invented a new alignment algorithm.

## What to emphasize

- The pipeline is manifest-first: exported data is tied to dataset revisions, hashes, filters, and environment metadata.
- Data quality is quantified before model claims are made.
- Preference construction is explicit, especially for UltraFeedback-style DPO pairs.
- Evaluation is standardized so runs can be compared under identical settings.
- Ablations are pre-registered in `experiments/registry.yaml`, which makes experiments feel deliberate rather than improvised.

## Concrete numbers you can cite

These are from the committed data-plane measurements in `docs/MEASURED_FINDINGS.md`:

- SFT export: 2000 rows, mean output length about 255 chars, duplicate fraction 0.0000.
- DPO export: 2000 rows, chosen mean length about 1279.6 chars, rejected mean about 1131.9 chars.
- DPO pairs: chosen was longer than rejected about 55.6% of the time, with a very low shared-prefix rate of 0.75%.

Use these as evidence that you measured the data, not just trained on it.

## Architecture walkthrough

### 1. Data preparation

The preparation script reads a YAML recipe from `recipes/default.yaml`, loads the Hugging Face sources, filters rows by length and validity, and exports:

- `artifacts/data/sft.jsonl`
- `artifacts/data/dpo.jsonl`
- `artifacts/data/dataset_info.json`
- `artifacts/data_manifest.json`

This is the strongest engineering part of the repo because it makes the dataset itself reproducible.

### 2. Data quality

`tools/data_quality_report.py` computes:

- approximate duplicate fraction using normalized SHA-256 hashes
- output length distribution
- trigram repetition for SFT outputs
- chosen vs rejected length skew for DPO
- shared-prefix rate for preference pairs

That lets you say, "we don't just train; we inspect the export before trusting it."

### 3. Training

The training layer is intentionally thin and uses LlamaFactory configs:

- `configs/train/llamafactory_qwen25_15b_lora_sft.yaml`
- `configs/train/llamafactory_qwen25_15b_lora_dpo.yaml`
- `configs/train/llamafactory_qwen25_15b_lora_cpt_smoke.yaml`

The repo is designed to keep configuration, scripts, and documentation aligned.

### 4. Evaluation

`configs/eval/lm_eval_tasks.txt` freezes the task list, and `scripts/eval/benchmarks.sh` writes results into `artifacts/eval/`. Then `tools/compare_eval_runs.py` compares runs with a consistent metric-selection rule.

### 5. Serving

`scripts/serve/vllm.sh` provides an optional serving path after checkpoint merge.

## Best interview framing

If someone asks "what did you build?", the safest and strongest answer is:

"I built a reproducible post-training stack where data exports are versioned and quality-scored, preference construction is explicit, and evaluation results are diffed automatically. The point is to make SFT and DPO experiments behave like scientific experiments instead of notebook one-offs."

## Questions you are likely to get

### "What problem does this solve?"

It solves experiment drift. When datasets, filters, eval tasks, and checkpoint handling are not frozen, it becomes hard to know whether a score change came from the model or from the pipeline.

### "What is actually novel here?"

Not the underlying training algorithms. The novelty is the reproducible experimental wrapper: manifests, quality checks, pre-registered ablations, and standardized eval diffs.

### "Why SFT and DPO?"

SFT gives a supervised instruction-following baseline. DPO adds preference optimization on top. Having both lets you compare whether preference tuning adds value beyond supervised adaptation.

### "How do you know the data is good?"

I don't claim it is perfect; I claim it is measured. I check duplicate proxies, output length tails, repetition, and DPO pair structure before making model claims.

### "What's the biggest limitation?"

The repo does not prove benchmark gains by itself. You still need GPU-backed training and evaluation runs to produce the model-plane numbers in `docs/BENCHMARK_TABLE.md`.

### "Why use a small, fixed eval set?"

Because consistency matters more than chasing a changing leaderboard. A frozen task list makes before/after comparisons meaningful.

## Honest caveats to mention

- CI only smoke-tests the harness with `gpt2`; it is not evidence about the 1.5B/7B model quality.
- The measured data stats describe the exported JSONL, not the full Hugging Face datasets.
- Row caps use the first passing rows in dataset order, so the export is not an i.i.d. sample unless you change the logic.
- The project is a post-training stack, not a from-scratch pretraining repo.

## If you need a demo flow

1. Show the README's pipeline overview.
2. Open `docs/MEASURED_FINDINGS.md` and point to the measured data stats.
3. Open `docs/RESULTS.md` and explain how baseline vs SFT vs DPO comparison works.
4. Open `experiments/registry.yaml` and show that ablations are pre-registered.
5. End with the honest limitation: "we still need actual GPU runs for model-plane claims."

## Good "tell me about a challenge" story

A strong story here is that post-training pipelines are fragile because tiny changes in source data, filtering, or evaluation settings can change results. The project addresses that by making data export, QA, and eval reproducible. That is a useful engineering answer even if benchmark deltas are modest.

## File references worth mentioning

- [README.md](C:/Users/ASUS/Desktop/PROJECTS/LLM_Fine-Tuning/repro-llm-stack/README.md)
- [docs/MEASURED_FINDINGS.md](C:/Users/ASUS/Desktop/PROJECTS/LLM_Fine-Tuning/repro-llm-stack/docs/MEASURED_FINDINGS.md)
- [docs/RESULTS.md](C:/Users/ASUS/Desktop/PROJECTS/LLM_Fine-Tuning/repro-llm-stack/docs/RESULTS.md)
- [docs/RESEARCH.md](C:/Users/ASUS/Desktop/PROJECTS/LLM_Fine-Tuning/repro-llm-stack/docs/RESEARCH.md)
- [docs/PREFERENCE_AND_DATA.md](C:/Users/ASUS/Desktop/PROJECTS/LLM_Fine-Tuning/repro-llm-stack/docs/PREFERENCE_AND_DATA.md)
- [docs/CI_AND_HARNESS.md](C:/Users/ASUS/Desktop/PROJECTS/LLM_Fine-Tuning/repro-llm-stack/docs/CI_AND_HARNESS.md)
- [experiments/registry.yaml](C:/Users/ASUS/Desktop/PROJECTS/LLM_Fine-Tuning/repro-llm-stack/experiments/registry.yaml)

