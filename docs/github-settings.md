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

## Later

- [ ] A ruleset on `main` that requires a pull request and every security job,
      and blocks force pushes and deletion. There are no rulesets today.
- [ ] GHCR package visibility.
