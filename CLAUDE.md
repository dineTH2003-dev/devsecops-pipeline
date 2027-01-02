# Project rules

A demo service (`app/`) protected by a DevSecOps pipeline. The pipeline is the product.

**Status:** complete for the local version: pull request, release and cluster gates,
nightly scan, exceptions, runbook. The GitHub settings in `docs/github-settings.md`
are applied: `main` accepts only pull requests with all ten checks green.
The AWS foundation in `infra/foundation` is live, and each release reaches ECR.
**In progress:** the temporary EKS cluster in `infra/cluster`. Next, only after the owner says
so: AWS detection services, which need an AWS upgrade that cannot be undone.

## Commands

- `make verify` runs every local check. Run it before every push.
- `make test-gates` proves that every gate blocks a bad input.
- `make cluster-up`, `make test-cluster` and `make cluster-down` manage the kind cluster.
- `make test-signatures` proves that only our release workflow's images may run.
- After a release, copy the new digest from its summary into `k8s/deployment.yaml` and
  the samples in `tests/`.
- `make cluster-report` shows audit results. `make test-audit` tests them.
- `make aws-foundation-plan` and `make aws-foundation-apply` manage the AWS foundation. Apply
  runs only the saved plan. Sign in first: `aws login --profile devsecops`.
- `make aws-plan`, `aws-up`, `aws-deploy`, `aws-test`, `aws-status` and `aws-down` manage the
  EKS cluster. It costs about $0.26 an hour until `aws-down`.
- `make run PORT=8081` starts the service. `make help` lists all targets.

## Working agreement

- One branch and one pull request per feature, named after the feature. Commit messages
  are short and say what changed.
- Committing, pushing and opening pull requests is allowed. Only the owner merges.
- Commits and pull requests carry only the owner's name.
- The kind cluster can exhaust the owner's memory (16 GB) when other apps are open, and Linux
  then kills Docker. Check `free -h` first, or let the pull request run it.
- Do not run `make verify` and `make test-gates` at the same time: both refresh the same
  Trivy database, and the scanner can crash.
- Ask before changing GitHub settings or deleting anything on GitHub.
- Never weaken, skip or make a check optional to get a pass.
- Never commit a real credential or ask for one in chat.
- Check official documentation for flags and versions. Report what was not run.

## Security rules

- Pin actions to a full commit SHA with a version comment, and images to a digest.
  Verify each SHA in the action's official repository.
- Workflows: `permissions: {}` at the top, least privilege per job, a timeout on every
  job, `persist-credentials: false`, no `pull_request_target`, no untrusted values in
  shell scripts, no secrets in scanner jobs.
- A scanner crash must fail the check. Every gate has a test with a bad and a good input.
- **Cluster safety:** the owner's kubeconfig contains real clusters. Use only
  `.local/kubeconfig`, which the Makefile exports. Never run bare `kubectl` or `helm`.
- **AWS safety:** show the plan and its cost, and wait for the owner's yes before every
  apply. Use only the `devsecops` profile; `default` may belong to another project.
- No AWS access keys. Pull requests and CI checks get no AWS access.
- Never commit state, plans, `.tfvars`, the account ID or an IP address.

## Decisions

- Node.js 26 LTS; TypeScript 7; `node:test`; no runtime dependencies.
- Image owner in lowercase: `ghcr.io/dineth2003-dev/`.
- AWS region `ap-south-1`: the account's policy blocks the others.
- Gatekeeper and gator stay on the same version (3.24.0).
