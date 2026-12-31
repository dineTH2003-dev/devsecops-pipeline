# GitHub settings checklist

The owner applies these. "Now" is the state read from the GitHub API on 31 December 2026.

## Repository protection

| Setting | Where (repository Settings) | Now | Wanted |
|---------|------------------------------|-----|--------|
| Secret scanning | Advanced Security | on | on |
| Push protection | Advanced Security | on | on |
| Dependabot alerts | Advanced Security | **off** | on |
| Dependabot security updates | Advanced Security | **off** | on |
| Private vulnerability reporting | Advanced Security | **off** | on (`SECURITY.md` relies on it) |
| Require actions to be pinned to a full-length commit SHA | Actions > General | **off** | on |
| Default workflow permissions | Actions > General | read | read |
| Actions may create or approve pull requests | Actions > General | off | off |
| Approval for fork pull request workflows | Actions > General | first-time contributors | all external contributors |

- [ ] Dependabot alerts and security updates on
- [ ] Private vulnerability reporting on
- [ ] SHA-pinned actions required
- [ ] Fork workflow approval required for all external contributors
- [ ] Passkey or hardware key on the owner account

## Protect main

`.github/rulesets/main.json` requires a pull request and all nine checks, and blocks
force pushes and deletion. It has no bypass, not even for the owner. It asks for no
approving review, because GitHub does not let a sole maintainer approve their own
pull request. Raise `required_approving_review_count` when a second person joins.

```sh
gh api --method POST repos/dineTH2003-dev/devsecops-pipeline/rulesets --input .github/rulesets/main.json
```

- [ ] Ruleset applied

## Already done

- The GHCR package is public, so a cluster can pull it without credentials.
