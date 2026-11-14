# Secrets Exposure Audit Report

**Application**: Pawkets (Habit Pet)  
**Date**: September 25, 2026  
**Auditor**: Automated Security Scanner & Agent  
**Checklist Domain**: SECRETS_EXPOSURE (Pre-Launch Security Checklist)

---

## 1. Executive Summary
An exhaustive audit of the codebase, version control repository, configuration files, and build scripts was performed to identify any exposed credentials, API keys, private keys, database connection strings, or cloud tokens.

## 2. Findings & Inventory

| Item / File | Status | Severity | Details |
|---|---|---|---|
| `lib/core/constants/brevo_config.dart` | **PASS** | LOW | No hardcoded API keys. Configured via `--dart-define=TRANSACTIONAL_EMAIL_URL`. |
| `lib/core/constants/supabase_config.dart` | **PASS** | LOW | URL and anonKey loaded via `--dart-define=SUPABASE_URL` and `SUPABASE_ANON_KEY`. |
| `android/app/build.gradle.kts` | **PASS** | LOW | Reads signing keys from `System.getenv` or gitignored `key.properties`. |
| `android/key.properties.example` | **PASS** | INFO | Contains mock placeholder values only. |
| `.gitignore` | **REMEDIATED** | HIGH | Previously lacked `.env`, `.env.*`, `*.pem`, `*.key`. Exclusions added. |
| Git History & Tracked Files | **PASS** | INFO | No production secret keys or tokens committed to git history. |

## 3. Vulnerability Details
- **Issue**: Environment files (`.env`, `.env.local`) and private certificates were not explicitly blacklisted in `.gitignore`. If a developer created a `.env` file locally to test variables, Git could stage it.
- **Remediation**: Added explicit wildcard ignore rules for `.env`, `.env.*`, `*.pem`, `*.key`, `*.cert`, `*.p12`, `*.pfx`.

## 4. Conclusion
With `.gitignore` hardened and all API configuration strictly supplied via secure compilation flags (`--dart-define`), the application contains zero client-side secret leaks.
