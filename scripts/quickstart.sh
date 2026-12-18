#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="189"
SKILL_SLUG="llm-fine-tuning-lora-dpo-prep"
REPO_URL="https://github.com/vbc-official/llm-fine-tuning-lora-dpo-prep.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Base Model & Method" "Target open-weight or hosted base model, chat template, and SFT vs. LoRA vs. DPO."
  printf '  - %s: %s\n' "Raw Interaction Logs" "Production traces, expert-written gold outputs, or rejected/chosen preference pairs."
  printf '  - %s: %s\n' "Task Evaluation Suite" "Locked holdout benchmark measuring both target task accuracy and general regression."
  printf '  - %s: %s\n' "Privacy & PII Rules" "Redaction requirements before training data leaves production storage."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Cleaned, PII-redacted, deduplicated JSONL training and validation datasets."
  printf '%s\n' "2. [ ] Schema and chat-template validation script passing 100% of records."
  printf '%s\n' "3. [ ] Token-length distribution and category stratification report."
  printf '%s\n' "4. [ ] Baseline vs. pilot LoRA/DPO evaluation comparison."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Verify Fine-Tuning Justification and Baseline"
  printf '   - %s\n' "Measure the current prompted baseline and frontier-model ceiling on the locked eval set."
  printf '   - %s\n' "Confirm the task has repeatable input-output structure rather than requiring up-to-date external facts (which belong in RAG)."
  printf '%s\n' "2. Clean, Redact, and Deduplicate Raw Examples"
  printf '   - %s\n' "Strip PII, secrets, and malformed or truncated assistant turns."
  printf '   - %s\n' "Run exact hash plus MinHash/embedding deduplication so near-identical prompts do not skew training or leak into validation."
  printf '%s\n' "3. Format SFT or DPO Preference Records"
  printf '   - %s\n' "For SFT/LoRA, format records in the exact target chat template (`messages` with `system`, `user`, `assistant`) and validate every assistant JSON output against the production schema."
  printf '   - %s\n' "For DPO, construct `(prompt, chosen, rejected)` triplets where `chosen` and `rejected` differ meaningfully on the target alignment dimension rather than trivial length."
  printf '%s\n' "4. Create Leakage-Free Stratified Splits"
  printf '   - %s\n' "Split by group key (`user_id` or `source_doc_id`) into Train (85%), Validation (10%), and Holdout Test (5%)."
  printf '   - %s\n' "Balance categories and difficulty tiers across splits."
  printf '%s\n' "5. Validate Token Lengths and Run Small Pilot"
  printf '   - %s\n' "Inspect the token-length histogram to ensure <= 1% of examples exceed `max_seq_len` (never silently truncate targets)."
  printf '   - %s\n' "Train a small pilot LoRA checkpoint and evaluate both target metrics and general capability retention before scaling."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "Group-Split Invariant: `intersection(train_group_ids, test_group_ids) == empty` to prevent memorizing user or document templates."
  printf '  * %s\n' "Target-Only Loss Masking: Compute SFT cross-entropy loss only on assistant response tokens, masking system/user prompt tokens."
  printf '  * %s\n' "DPO Length Balance: Verify `mean_len(chosen)` is close to `mean_len(rejected)` so DPO does not learn a spurious 'longer is better' bias."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
