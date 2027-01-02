# Accepted risks

Fix the problem first. Use an exception only when a high or critical image
vulnerability has a fix that we cannot apply yet, or when it cannot affect us.
Terraform findings have their own form, described below. No other gate can be bypassed.

Add an entry to `accepted-risks.json` in a pull request:

```json
[
  {
    "id": "CVE-2026-12345",
    "reason": "The vulnerable function is never called. Waiting for the next base image.",
    "owner": "dineTH2003-dev",
    "expires": "2027-01-31"
  }
]
```

- `id`: a CVE or GHSA identifier.
- `reason`: why this is safe for now, in at least 20 characters.
- `owner`: the GitHub username of the person who must resolve it.
- `expires`: the last day it is valid, at most 90 days away.

`make check-exceptions` rejects an entry that is incomplete, expired or valid for too
long. An expired entry fails pull requests and the nightly scan, so it cannot be
forgotten. To renew one, open a new pull request with a current reason.

## Terraform

Put the exception directly above the one resource that it covers, with the reason and the
owner in the comment before it:

```hcl
# Accepted risk: why this is safe for now. Owner: dineTH2003-dev.
#trivy:ignore:AWS-0132:exp:2027-04-01
resource "..." "..." {
```

It covers only that resource and that check. `make scan-terraform` rejects an entry without
an expiry date, expired, or valid for more than 90 days.
If Semgrep reports the same thing, add `# nosemgrep: rule-name` at the end of the resource line, below the dated one.
Semgrep entries cannot expire by themselves, so the check refuses one without a dated line.
