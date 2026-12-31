# Accepted risks

Fix the problem first. Use an exception only when a high or critical image
vulnerability has a fix that we cannot apply yet, or when it cannot affect us.
No other gate can be bypassed this way.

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
