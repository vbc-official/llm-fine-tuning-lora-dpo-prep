# Preparing Clean Datasets for LoRA Fine-Tuning and DPO Alignment (Chuẩn bị tập dữ liệu sạch cho LoRA Fine-Tuning và căn chỉnh DPO)

> **Category / Danh mục:** AI, LLM & Agent Engineering | **Repository:** `vbc-official/llm-fine-tuning-lora-dpo-prep` | **License:** MIT

- **EN:** Prepares deduplicated, leakage-free SFT and DPO preference datasets for LoRA fine-tuning with strict schema formatting, quality filtering, and train/validation/test stratification.
- **VI:** **Chuẩn bị tập dữ liệu sạch cho LoRA Fine-Tuning và căn chỉnh DPO** - Chuẩn bị tập dữ liệu SFT và cặp ưu tiên DPO đã khử trùng lặp, không rò rỉ dữ liệu cho tinh chỉnh LoRA với định dạng schema chuẩn, lọc chất lượng và phân tầng train/val/test.

---

## 1. Overview & Core Capabilities / Tổng quan & Chức năng

This bilingual SEO skill equips AI agents and practitioners with a complete, repeatable execution workflow for **Preparing Clean Datasets for LoRA Fine-Tuning and DPO Alignment** (**Chuẩn bị tập dữ liệu sạch cho LoRA Fine-Tuning và căn chỉnh DPO**):
1. **Input Schema Enforcement / Kiểm tra đầu vào:** Validates 4 required input fields before execution begins.
2. **Structured 5-Step Workflow / Quy trình 5 bước chuẩn:** Guides execution from discovery and standards checks through final deliverable generation.
3. **Guardrails & Quality Gate / Kiểm soát chất lượng:** Enforces domain rules, highlights common failure modes, and provides a 4-item verification checklist.

## 2. When to Use & Sample Prompts / Khi nào sử dụng & Câu lệnh mẫu

- Prompting and few-shot examples have hit a quality or latency ceiling on a well-defined task and you need a smaller fine-tuned model.
- Aligning model tone, refusal behavior, or concise formatting using Direct Preference Optimization (DPO) pairs.
- Diagnosing why a LoRA fine-tune regressed on general capabilities or memorized training artifacts.

**Sample Prompts (EN / VI):**
- *"Use `llm-fine-tuning-lora-dpo-prep` to execute Preparing Clean Datasets for LoRA Fine-Tuning and DPO Alignment for my current project."*
- *"Áp dụng skill `llm-fine-tuning-lora-dpo-prep` (Chuẩn bị tập dữ liệu sạch cho LoRA Fine-Tuning và căn chỉnh DPO) cho dự án hiện tại và xuất checklist nghiệm thu."*
- *"Generate the required input template and verification checklist for Preparing Clean Datasets for LoRA Fine-Tuning and DPO Alignment."*

## 3. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn

- Exhaust prompt engineering, structured outputs, and RAG first; fine-tune for consistent style, domain-specific schemas, or distilling a frontier model into a small fast model.
- Data quality and diversity beat raw volume: 500 to 2,000 curated, verified examples outperform 50,000 noisy logs.
- Eliminate train/eval leakage via exact and near-duplicate deduplication grouped by user/session/document.
- Keep the exact inference system prompt and chat template consistent between training and serving.

## 4. Required Inputs / Dữ liệu đầu vào

| Input Field | Requirement & Format |
| :--- | :--- |
| **Base Model & Method** | Target open-weight or hosted base model, chat template, and SFT vs. LoRA vs. DPO. |
| **Raw Interaction Logs** | Production traces, expert-written gold outputs, or rejected/chosen preference pairs. |
| **Task Evaluation Suite** | Locked holdout benchmark measuring both target task accuracy and general regression. |
| **Privacy & PII Rules** | Redaction requirements before training data leaves production storage. |

**Sample JSON Payload (`input.json`):**
```json
{
  "Base Model & Method": "<Target open-weight or hosted base model, chat te>",
  "Raw Interaction Logs": "<Production traces, expert-written gold outputs, >",
  "Task Evaluation Suite": "<Locked holdout benchmark measuring both target t>",
  "Privacy & PII Rules": "<Redaction requirements before training data leav>"
}
```

## 5. Step-by-Step Workflow / Quy trình thực hiện từng bước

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

## 6. Rules, Formulas & Guardrails / Quy tắc & Định mức kiểm soát

- Group-Split Invariant: `intersection(train_group_ids, test_group_ids) == empty` to prevent memorizing user or document templates.
- Target-Only Loss Masking: Compute SFT cross-entropy loss only on assistant response tokens, masking system/user prompt tokens.
- DPO Length Balance: Verify `mean_len(chosen)` is close to `mean_len(rejected)` so DPO does not learn a spurious 'longer is better' bias.

## 7. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu

### Common Pitfalls to Avoid
- [!] Training on unvalidated LLM-generated synthetic outputs that contain subtle schema or factual errors.
- [!] Using a different system prompt format during training than in production inference, causing distribution mismatch.
- [!] Evaluating only on training loss instead of held-out task evals and regression benchmarks.

### Verification Checklist
- [ ] Cleaned, PII-redacted, deduplicated JSONL training and validation datasets.
- [ ] Schema and chat-template validation script passing 100% of records.
- [ ] Token-length distribution and category stratification report.
- [ ] Baseline vs. pilot LoRA/DPO evaluation comparison.

## 8. Installation & Repository Layout / Hướng dẫn Cài đặt & Cấu trúc Kho

### Quick Install / Cài đặt nhanh
```bash
git clone https://github.com/vbc-official/llm-fine-tuning-lora-dpo-prep.git
```

- **Antigravity Plugin:** Copy this repository into `%USERPROFILE%\.gemini\config\plugins\llm-fine-tuning-lora-dpo-prep` (Windows) or `~/.gemini/config/plugins/llm-fine-tuning-lora-dpo-prep` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** Copy `skills/llm-fine-tuning-lora-dpo-prep/` into `.agents/skills/llm-fine-tuning-lora-dpo-prep` or `.claude/skills/llm-fine-tuning-lora-dpo-prep`.

### Repository Layout / Cấu trúc tệp
```text
llm-fine-tuning-lora-dpo-prep/
├── SKILL.md                              # Bilingual EN/VI agent instruction specification
├── skills/llm-fine-tuning-lora-dpo-prep/SKILL.md         # Plugin-compatible skill path
├── plugin.json                           # Antigravity plugin manifest
├── README.md                             # Bilingual EN/VI user & SEO guide
└── assets/icon.svg
```

## License / Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
