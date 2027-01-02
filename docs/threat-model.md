# Threat model

**Scope:** the path from a proposed change to a workload running in the local
kind cluster, and the copy of each release in Amazon ECR. EKS is not covered yet.

## What we protect

1. Integrity of `main` and of the images built from it.
2. Credentials: the workflow `GITHUB_TOKEN`, the OIDC signing identity and any
   developer secret.
3. The AWS account: its role for publishing, and the Terraform state.
4. The cluster, and the workloads already running in it.

## Trust boundaries

```text
contributor --PR--> GitHub Actions --merge--> release job --digest--> GHCR --> cluster
 (untrusted)        (runs untrusted code,     (can publish            (admission
                     so holds no secrets)      and sign)               decides)
```

## Threats and controls

| # | Threat | Main control |
|---|--------|--------------|
| 1 | A credential is committed | Push protection; TruffleHog over full history |
| 2 | A change adds a code flaw such as injection | Semgrep; code review |
| 3 | A dependency is vulnerable or malicious | Lockfile hashes, install scripts off, npm audit, Dependabot with a delay |
| 4 | An action or scanner tag is moved to malicious code | Pins to commit SHA or digest, enforced by a repository setting |
| 5 | A pull request steals a token or alters the pipeline | No `pull_request_target`, empty default permissions, no secrets in scanner jobs, zizmor |
| 6 | The image contains known vulnerabilities | Minimal pinned base image; Trivy; nightly rescan |
| 7 | A workload runs with excess privilege | "Restricted" manifests; gator in CI; Gatekeeper and Pod Security Admission |
| 8 | An image not built by our pipeline is deployed | Registry allow-list; attestation checked at admission |
| 9 | A bad workload predates a policy | Gatekeeper audit |
| 10 | A check is skipped, or a scanner crash passes | Required checks; fail on error; a test for every gate |
| 11 | Another repository, branch or fork uses our AWS role | Trust policy with one exact subject, including numeric repository IDs; environment limited to `main` |
| 12 | The publish role is misused | It can only add images to one repository; tags are immutable; sessions end after 15 minutes |
| 13 | Terraform state leaks or is lost | Private, encrypted, versioned bucket; no secrets in the state |
| 14 | The AWS bill grows unnoticed | Budget alerts at 50%, 80% and 100%. They warn and do not stop spending |
| 15 | The demo service is abused | Allow-list input validation, request timeouts, no runtime dependencies |

## Accepted risks

- **The maintainer is trusted.** One person owns the repository and can change its
  settings, so a stolen maintainer account defeats most controls. Use a passkey or
  hardware key.
- **Scanners find known problems.** New vulnerabilities and logic flaws can pass.
- **GitHub, GHCR and Sigstore are trusted** to run jobs and issue identities honestly.
- **The service has no authentication or rate limit.** It holds no data and is not
  exposed to the internet.

- **The owner's AWS sign-in has full access.** It is short-lived, and no access key exists.

Review this page when a change adds a trust boundary, and before the EKS version.
