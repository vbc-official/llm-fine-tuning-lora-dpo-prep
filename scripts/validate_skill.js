#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");

const SKILL_SPEC = {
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
};

function buildTemplate() {
  const tpl = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    tpl[item.field] = "";
  }
  return tpl;
}

function validateInput(payload) {
  const present = [];
  const missing = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const val = payload[item.field];
    if (val === undefined || val === null || String(val).trim() === "") missing.push(item.field);
    else present.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const score = total > 0 ? Math.round((present.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missing.length === 0, readinessPercent: score, presentFields: present, missingFields: missing };
}

function main() {
  const args = process.argv.slice(2);
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const target = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(target, JSON.stringify(buildTemplate(), null, 2) + "\n", "utf8");
    console.log("Created template:", target);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const result = validateInput(JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")));
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  if (args.includes("--checklist")) {
    SKILL_SPEC.checklist.forEach((item, i) => console.log(`${i + 1}. [ ] ${item}`));
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    requiredFields: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { SKILL_SPEC, buildTemplate, validateInput };
