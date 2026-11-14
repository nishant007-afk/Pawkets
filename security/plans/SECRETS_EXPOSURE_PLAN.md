# Secrets Exposure Remediation & Prevention Plan

**Application**: Pawkets (Habit Pet)  
**Status**: Implemented & Verified  

---

## 1. Action Items
1. **Repository Hygiene**:
   - Update `.gitignore` with standard secret and environment file patterns:
     ```gitignore
     # Environment & Secret files
     .env
     .env.*
     *.env
     *.pem
     *.key
     *.cert
     *.p12
     *.pfx
     ```
   - *Status*: Completed.
2. **Build-Time Injections**:
   - Ensure developers use compile-time `--dart-define` parameters for backend URLs and anonymous keys during production releases:
     ```bash
     flutter build apk --release \
       --dart-define=SUPABASE_URL=https://<your-project>.supabase.co \
       --dart-define=SUPABASE_ANON_KEY=<your-anon-key> \
       --dart-define=TRANSACTIONAL_EMAIL_URL=https://<your-edge-function>
     ```
   - *Status*: Verified.
3. **CI/CD Secret Scanning**:
   - Recommend implementing a GitHub Actions workflow with `trufflehog` or `gitleaks` to block any PR introducing credentials.
