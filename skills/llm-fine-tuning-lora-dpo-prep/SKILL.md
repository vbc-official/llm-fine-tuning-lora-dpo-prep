---
name: llm-fine-tuning-lora-dpo-prep
description: >-
  Use when: Prompting and few-shot examples have hit a quality or latency ceiling on a well-defined task and you need a smaller fine-tuned model. Prepares deduplicated, leakage-free SFT and DPO preference datasets for LoRA fine-tuning with strict schema formatting, quality filtering, and train/validation/test stratification. Produces: Cleaned, PII-redacted, deduplicated JSONL training and validation datasets. | Kích hoạt khi cần: Chuẩn bị tập dữ liệu sạch cho LoRA Fine-Tuning và căn chỉnh DPO - Chuẩn bị tập dữ liệu SFT và cặp ưu tiên DPO đã khử trùng lặp, không rò rỉ dữ liệu cho tinh chỉnh LoRA với định dạng schema chuẩn, lọc chất lượng và phân tầng train/val/test..
---

# Preparing Clean Datasets for LoRA Fine-Tuning and DPO Alignment (Chuẩn bị tập dữ liệu sạch cho LoRA Fine-Tuning và căn chỉnh DPO)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** AI, LLM & Agent Engineering | **Repository:** `vbc-official/llm-fine-tuning-lora-dpo-prep`
> **VI Summary:** Chuẩn bị tập dữ liệu SFT và cặp ưu tiên DPO đã khử trùng lặp, không rò rỉ dữ liệu cho tinh chỉnh LoRA với định dạng schema chuẩn, lọc chất lượng và phân tầng train/val/test.

## 1. When to Use / Khi nào kích hoạt
- Prompting and few-shot examples have hit a quality or latency ceiling on a well-defined task and you need a smaller fine-tuned model.
- Aligning model tone, refusal behavior, or concise formatting using Direct Preference Optimization (DPO) pairs.
- Diagnosing why a LoRA fine-tune regressed on general capabilities or memorized training artifacts.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Exhaust prompt engineering, structured outputs, and RAG first; fine-tune for consistent style, domain-specific schemas, or distilling a frontier model into a small fast model.
- Data quality and diversity beat raw volume: 500 to 2,000 curated, verified examples outperform 50,000 noisy logs.
- Eliminate train/eval leakage via exact and near-duplicate deduplication grouped by user/session/document.
- Keep the exact inference system prompt and chat template consistent between training and serving.

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Base Model & Method** | Target open-weight or hosted base model, chat template, and SFT vs. LoRA vs. DPO. |
| **Raw Interaction Logs** | Production traces, expert-written gold outputs, or rejected/chosen preference pairs. |
| **Task Evaluation Suite** | Locked holdout benchmark measuring both target task accuracy and general regression. |
| **Privacy & PII Rules** | Redaction requirements before training data leaves production storage. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
### Step 1: Verify Fine-Tuning Justification and Baseline
  - Measure the current prompted baseline and frontier-model ceiling on the locked eval set.
  - Confirm the task has repeatable input-output structure rather than requiring up-to-date external facts (which belong in RAG).

### Step 2: Clean, Redact, and Deduplicate Raw Examples
  - Strip PII, secrets, and malformed or truncated assistant turns.
  - Run exact hash plus MinHash/embedding deduplication so near-identical prompts do not skew training or leak into validation.

### Step 3: Format SFT or DPO Preference Records
  - For SFT/LoRA, format records in the exact target chat template (`messages` with `system`, `user`, `assistant`) and validate every assistant JSON output against the production schema.
  - For DPO, construct `(prompt, chosen, rejected)` triplets where `chosen` and `rejected` differ meaningfully on the target alignment dimension rather than trivial length.

### Step 4: Create Leakage-Free Stratified Splits
  - Split by group key (`user_id` or `source_doc_id`) into Train (85%), Validation (10%), and Holdout Test (5%).
  - Balance categories and difficulty tiers across splits.

### Step 5: Validate Token Lengths and Run Small Pilot
  - Inspect the token-length histogram to ensure <= 1% of examples exceed `max_seq_len` (never silently truncate targets).
  - Train a small pilot LoRA checkpoint and evaluate both target metrics and general capability retention before scaling.

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- Group-Split Invariant: `intersection(train_group_ids, test_group_ids) == empty` to prevent memorizing user or document templates.
- Target-Only Loss Masking: Compute SFT cross-entropy loss only on assistant response tokens, masking system/user prompt tokens.
- DPO Length Balance: Verify `mean_len(chosen)` is close to `mean_len(rejected)` so DPO does not learn a spurious 'longer is better' bias.

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Training on unvalidated LLM-generated synthetic outputs that contain subtle schema or factual errors.
- [!] Using a different system prompt format during training than in production inference, causing distribution mismatch.
- [!] Evaluating only on training loss instead of held-out task evals and regression benchmarks.

### Verification Checklist
- [ ] Cleaned, PII-redacted, deduplicated JSONL training and validation datasets.
- [ ] Schema and chat-template validation script passing 100% of records.
- [ ] Token-length distribution and category stratification report.
- [ ] Baseline vs. pilot LoRA/DPO evaluation comparison.
