#!/usr/bin/env python3
"""Python runner and input validator for llm-fine-tuning-lora-dpo-prep."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "189",
  "slug": "llm-fine-tuning-lora-dpo-prep",
  "title": "Preparing Clean Datasets for LoRA Fine-Tuning and DPO Alignment",
  "description": "Prepares deduplicated, leakage-free SFT and DPO preference datasets for LoRA fine-tuning with strict schema formatting, quality filtering, and train/validation/test stratification.",
  "category": "AI, LLM & Agent Engineering",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Base Model & Method",
      "detail": "Target open-weight or hosted base model, chat template, and SFT vs. LoRA vs. DPO."
    },
    {
      "field": "Raw Interaction Logs",
      "detail": "Production traces, expert-written gold outputs, or rejected/chosen preference pairs."
    },
    {
      "field": "Task Evaluation Suite",
      "detail": "Locked holdout benchmark measuring both target task accuracy and general regression."
    },
    {
      "field": "Privacy & PII Rules",
      "detail": "Redaction requirements before training data leaves production storage."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Verify Fine-Tuning Justification and Baseline",
      "actions": [
        "Measure the current prompted baseline and frontier-model ceiling on the locked eval set.",
        "Confirm the task has repeatable input-output structure rather than requiring up-to-date external facts (which belong in RAG)."
      ]
    },
    {
      "stepTitle": "Clean, Redact, and Deduplicate Raw Examples",
      "actions": [
        "Strip PII, secrets, and malformed or truncated assistant turns.",
        "Run exact hash plus MinHash/embedding deduplication so near-identical prompts do not skew training or leak into validation."
      ]
    },
    {
      "stepTitle": "Format SFT or DPO Preference Records",
      "actions": [
        "For SFT/LoRA, format records in the exact target chat template (`messages` with `system`, `user`, `assistant`) and validate every assistant JSON output against the production schema.",
        "For DPO, construct `(prompt, chosen, rejected)` triplets where `chosen` and `rejected` differ meaningfully on the target alignment dimension rather than trivial length."
      ]
    },
    {
      "stepTitle": "Create Leakage-Free Stratified Splits",
      "actions": [
        "Split by group key (`user_id` or `source_doc_id`) into Train (85%), Validation (10%), and Holdout Test (5%).",
        "Balance categories and difficulty tiers across splits."
      ]
    },
    {
      "stepTitle": "Validate Token Lengths and Run Small Pilot",
      "actions": [
        "Inspect the token-length histogram to ensure <= 1% of examples exceed `max_seq_len` (never silently truncate targets).",
        "Train a small pilot LoRA checkpoint and evaluate both target metrics and general capability retention before scaling."
      ]
    }
  ],
  "rules": [
    "Group-Split Invariant: `intersection(train_group_ids, test_group_ids) == empty` to prevent memorizing user or document templates.",
    "Target-Only Loss Masking: Compute SFT cross-entropy loss only on assistant response tokens, masking system/user prompt tokens.",
    "DPO Length Balance: Verify `mean_len(chosen)` is close to `mean_len(rejected)` so DPO does not learn a spurious 'longer is better' bias."
  ],
  "pitfalls": [
    "Training on unvalidated LLM-generated synthetic outputs that contain subtle schema or factual errors.",
    "Using a different system prompt format during training than in production inference, causing distribution mismatch.",
    "Evaluating only on training loss instead of held-out task evals and regression benchmarks."
  ],
  "checklist": [
    "Cleaned, PII-redacted, deduplicated JSONL training and validation datasets.",
    "Schema and chat-template validation script passing 100% of records.",
    "Token-length distribution and category stratification report.",
    "Baseline vs. pilot LoRA/DPO evaluation comparison."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
