# Compliance table

How the controls relate to NIST SSDF 1.1 (SP 800-218) and the OWASP Top 10:2025. This
is a self-assessment of a demo project, not a certification. "Partly" and "No" are honest gaps.

## Controls

| Control | Evidence | SSDF | OWASP |
|---|---|---|---|
| Secret scan of the full history | `test-secrets.sh` | PS.1, PW.7 | A07 |
| Semgrep with public rules and our own | `test-code.sh` | PW.5, PW.7 | A05 |
| npm audit, locked versions, delayed updates | `test-dependencies.sh` | PW.4, RV.1 | A03 |
| Pinned actions and images, workflow checks | `test-workflows.sh`, `check-pins.sh` | PO.3, PO.5, PS.1 | A03, A08 |
| Minimal image, image scan | `test-container.sh` | PW.4, PW.6, PW.8 | A02, A03 |
| Restricted manifests, policies in CI | `test-manifests.sh` | PW.8, PW.9 | A02 |
| Admission control and audit | `test-admission.sh`, `test-audit.sh` | PW.9, PO.5 | A02 |
| SBOM and signed build attestation | `release.yml` | PS.2, PS.3 | A03, A08 |
| Terraform checks, AWS access without stored keys | `test-terraform.sh`, `release.yml` | PO.5, PS.1 | A01, A02 |
| Signature check in the cluster | `test-signatures.sh` | PS.2 | A08 |
| Security tab and nightly scan | `security.yml`, `scheduled.yml` | RV.1 | A09 |
| Accepted risks that expire | `test-exceptions.sh` | RV.2 | A03 |
| Every gate fails closed | exit code checks in `tests/gates/lib.sh` | PO.4 | A10 |

## NIST SSDF 1.1

| Practice | Covered | How, or what is missing |
|---|---|---|
| PO.1 Define security requirements | Partly | Threat model and `CLAUDE.md`. No formal requirements list |
| PO.2 Roles and responsibilities | No | One maintainer |
| PO.3 Supporting toolchains | Yes | Pinned tools that run the same locally and in CI |
| PO.4 Criteria for security checks | Yes | Each gate has a pass or fail rule and a test |
| PO.5 Secure development environments | Partly | Least privilege in CI. Developer machines are not covered |
| PS.1 Protect code from tampering | Yes | Ruleset on `main` without bypass. The owner can still change it |
| PS.2 Verify release integrity | Yes | Signed attestations, checked at admission |
| PS.3 Archive and protect releases | Partly | Digest, SBOM and provenance are kept. No retention policy |
| PW.1 Design to meet requirements | Partly | Threat model |
| PW.2 Review the design | No | No independent reviewer |
| PW.4 Reuse well-secured software | Yes | No runtime dependencies. The rest is locked and scanned |
| PW.5 Secure coding | Yes | Strict types, input allow-lists, Semgrep |
| PW.6 Secure build process | Yes | Pinned multi-stage build, separate publish job |
| PW.7 Review and analyse code | Partly | Automated. Human review depends on a second person |
| PW.8 Test executable code | Partly | Unit, HTTP, image and cluster tests. No fuzzing or dynamic scan |
| PW.9 Secure default settings | Yes | Restricted manifests, enforced by policy |
| RV.1 Find vulnerabilities continuously | Yes | Nightly scan, Dependabot, private reporting |
| RV.2 Assess and fix | Yes | Runbook and exceptions process |
| RV.3 Analyse root causes | Partly | The runbook asks for it. Nothing enforces it |

PW.3 is not listed because SSDF 1.1 moved it into PW.4.

## OWASP Top 10:2025

| Risk | Covered | How, or what is missing |
|---|---|---|
| A01 Broken Access Control | No | The service has no users or protected data |
| A02 Security Misconfiguration | Yes | Trivy config, Gatekeeper, Pod Security Admission |
| A03 Software Supply Chain Failures | Yes | Pins, lockfile, scans, SBOM, provenance |
| A04 Cryptographic Failures | No | The service stores nothing. TLS would be the ingress's job |
| A05 Injection | Yes | Semgrep and input allow-lists |
| A06 Insecure Design | Partly | Threat model |
| A07 Authentication Failures | Partly | Leaked credentials only. The service has no login |
| A08 Software or Data Integrity Failures | Yes | Only images our workflow signed may run |
| A09 Security Logging and Alerting Failures | Partly | Pipeline findings only. The service has no security log |
| A10 Mishandling of Exceptional Conditions | Partly | Gates fail closed. The service has tests for malformed requests |
