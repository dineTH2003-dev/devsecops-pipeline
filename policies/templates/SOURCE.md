# Source of these templates

Copied without changes from
[gatekeeper-library](https://github.com/open-policy-agent/gatekeeper-library) at commit
`b6285b3b42d1c967cc907973baf5912f28626f7f`:

| File | Path in `library/` |
|------|--------------------|
| `users.yaml` | `pod-security-policy/users/template.yaml` |
| `privileged-containers.yaml` | `pod-security-policy/privileged-containers/template.yaml` |
| `allow-privilege-escalation.yaml` | `pod-security-policy/allow-privilege-escalation/template.yaml` |
| `allowedrepos.yaml` | `general/allowedrepos/template.yaml` |
| `disallowedtags.yaml` | `general/disallowedtags/template.yaml` |
| `containerlimits.yaml` | `general/containerlimits/template.yaml` |

To update, copy the files from a newer commit, change the commit here and run
`make test-gates`.
