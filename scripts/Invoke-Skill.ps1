<#
.SYNOPSIS
PowerShell runner for standalone skill repository llm-fine-tuning-lora-dpo-prep.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/llm-fine-tuning-lora-dpo-prep'
)

$ErrorActionPreference = 'Stop'
$SkillId = '189'
$SkillSlug = 'llm-fine-tuning-lora-dpo-prep'
$RepoUrl = 'https://github.com/vbc-official/llm-fine-tuning-lora-dpo-prep.git'

$RequiredInputs = @(
    @{ Field = 'Base Model & Method'; Detail = 'Target open-weight or hosted base model, chat template, and SFT vs. LoRA vs. DPO.' },
    @{ Field = 'Raw Interaction Logs'; Detail = 'Production traces, expert-written gold outputs, or rejected/chosen preference pairs.' },
    @{ Field = 'Task Evaluation Suite'; Detail = 'Locked holdout benchmark measuring both target task accuracy and general regression.' },
    @{ Field = 'Privacy & PII Rules'; Detail = 'Redaction requirements before training data leaves production storage.' }
)
$Checklist = @(
    'Cleaned, PII-redacted, deduplicated JSONL training and validation datasets.',
    'Schema and chat-template validation script passing 100% of records.',
    'Token-length distribution and category stratification report.',
    'Baseline vs. pilot LoRA/DPO evaluation comparison.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Preparing Clean Datasets for LoRA Fine-Tuning and DPO Alignment'
            Category = 'AI, LLM & Agent Engineering'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
