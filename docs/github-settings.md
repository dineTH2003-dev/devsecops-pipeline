# GitHub settings checklist

"Now" is the state read from the GitHub API on 1 January 2027, after the settings were applied.

## Repository protection

| Setting | Where (repository Settings) | Now | Wanted |
|---------|------------------------------|-----|--------|
| Secret scanning | Advanced Security | on | on |
| Push protection | Advanced Security | on | on |
| Dependabot alerts | Advanced Security | on | on |
| Dependabot security updates | Advanced Security | on | on |
| Private vulnerability reporting | Advanced Security | on | on (`SECURITY.md` relies on it) |
| Require actions to be pinned to a full-length commit SHA | Actions > General | on | on |
| Default workflow permissions | Actions > General | read | read |
| Actions may create or approve pull requests | Actions > General | off | off |
| Approval for fork pull request workflows | Actions > General | all external contributors | all external contributors |

- [x] Dependabot alerts and security updates on
- [x] Private vulnerability reporting on
- [x] SHA-pinned actions required
- [x] Fork workflow approval required for all external contributors
- [ ] Passkey or hardware key on the owner account

## Protect main

`.github/rulesets/main.json` requires a pull request and all ten checks, and blocks
force pushes and deletion. It has no bypass, not even for the owner. It asks for no
approving review, because GitHub does not let a sole maintainer approve their own
pull request. Raise `required_approving_review_count` when a second person joins.

Command used to create it:

```sh
gh api --method POST repos/dineTH2003-dev/devsecops-pipeline/rulesets --input .github/rulesets/main.json
```

- [x] Ruleset applied

## Environment for AWS

`aws-ecr` lets the release workflow publish to ECR. AWS trusts only this environment.

- [x] Deployment branches: `main` only
- [x] Secret `AWS_ACCOUNT_ID`. It is not a credential, but a secret is hidden in public logs
- [x] Variable `AWS_REGION`

## Already done

- The GHCR package is public, so a cluster can pull it without credentials.
