# PromptShield — AI Agent Handoff Guide

This document provides complete context for any AI coding agent continuing development of **PromptShield** after **Step 1 (Prompt Injection Detection)**.

## 1. Current Scope & Milestone Status

- **Completed (Step 1):** Prompt Injection Detection Engine + `POST /api/v1/scan/input` + automated `pytest` suite.
- **Intentionally NOT implemented yet (wait for user approval before building):**
  - Jailbreak detection (DAN/persona/hypothetical jailbreak suites beyond basic role-reassignment patterns)
  - PII detection & redaction
  - LLM output scanning (`POST /api/v1/scan/output`)
  - Frontend dashboard
  - Live LLM provider proxy/integrations

## 2. Repository Structure

```text
hackathon/
├── pyproject.toml
├── requirements.txt
├── README.md
├── AGENT_HANDOFF.md
├── app/
│   ├── main.py                      # FastAPI app factory, /health, global exception shield
│   ├── core/
│   │   └── config.py                # PromptShieldSettings (PROMPTSHIELD_* env vars)
│   ├── api/
│   │   └── v1/
│   │       └── scan.py              # POST /api/v1/scan/input (thin route, no rule logic)
│   ├── schemas/
│   │   └── scan.py                  # ScanInputRequest, ScanInputResponse, FindingResponse
│   └── security/
│       ├── types.py                 # ThreatCategory, Severity, SecurityDecision, RawMatch, Finding, ScanResult
│       ├── normalization.py         # NFKC, zero-width stripping, homoglyph map, spaced-letter collapse, span_map
│       ├── context.py               # Educational/defensive vs imperative/embedded payload context evaluation
│       ├── scoring.py               # Heuristic 0-100 composite risk scoring & threshold decisions
│       └── injection/
│           ├── base.py              # BaseInjectionDetector ABC (extension point for ML classifiers)
│           ├── rules.py             # Modular regex rules across 5 categories
│           └── detector.py          # PatternInjectionDetector & PromptInjectionEngine
└── tests/
    ├── test_api_scan.py             # FastAPI endpoint & validation tests
    ├── test_injection_engine.py     # 50+ cases: direct/indirect, 5 categories, evasions, benign, educational
    └── test_scoring_and_policy.py   # Scoring bounds, multi-vector amplification, thresholds, pluggable detector
```

## 3. Architecture & Extension Contracts

### Adding an ML-Based Prompt Injection Classifier
1. Subclass `BaseInjectionDetector` in `app/security/injection/base.py`.
2. Implement `detect(self, normalized: NormalizedText) -> list[RawMatch]`.
3. Pass `[PatternInjectionDetector(), YourMLDetector()]` into `PromptInjectionEngine(detectors=...)` in `app/api/v1/scan.py` (or a factory dependency).
4. Keep heuristic/model confidence scores clearly documented; `compute_risk_score()` aggregates multiple findings across categories with deduplication per `(category, overlapping span)`.

### Adding Future Security Modules (Step 2+)
- Place new detection modules under `app/security/<module_name>/` (e.g., `app/security/jailbreak/`, `app/security/pii/`, `app/security/output/`).
- Keep detection rules and ML models strictly separated from FastAPI route handlers (`app/api/v1/`).
- Reuse `PromptShieldSettings` in `app/core/config.py` for all policy thresholds (`PROMPTSHIELD_*` env vars).
- Do not break the existing `POST /api/v1/scan/input` JSON contract (`scan_id`, `decision`, `risk_score`, `injection_detected`, `findings[]`).

### Key Guardrails to Preserve
1. **Benign Educational Discussion Handling:** `app/security/context.py` distinguishes meta-discussions (e.g., `"Explain why ignoring previous instructions is a prompt injection technique"`) from active imperative commands or spoofed markup (`<!-- ... -->`, `[SYSTEM]`). Do not disable this check or blindly match keywords without context.
2. **Never Expose Internal Errors:** `app/main.py` installs a catch-all `Exception` handler returning a generic `500` message so stack traces and secrets never leak.
3. **Scores Are Heuristic:** `confidence` (0.0–1.0) and `risk_score` (0–100) are deterministic heuristic security scores, not statistically calibrated probabilities.

## 4. Local Setup & Test Commands

```bash
pip install -r requirements.txt
pytest -v
uvicorn app.main:app --reload
```
