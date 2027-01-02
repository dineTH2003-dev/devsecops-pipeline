# devsecops-pipeline

[![security](https://github.com/dineTH2003-dev/devsecops-pipeline/actions/workflows/security.yml/badge.svg?branch=main)](https://github.com/dineTH2003-dev/devsecops-pipeline/actions/workflows/security.yml)
[![release](https://github.com/dineTH2003-dev/devsecops-pipeline/actions/workflows/release.yml/badge.svg)](https://github.com/dineTH2003-dev/devsecops-pipeline/actions/workflows/release.yml)

A small service and a security pipeline that blocks unsafe changes at three gates: the
pull request, the release from `main`, and the Kubernetes cluster. Every gate has an
automated test that feeds it a bad input and passes only if the gate blocks it for the
right reason.

```mermaid
flowchart LR
  dev[Developer] -->|pull request| pr

  subgraph pr[Gate 1: pull request]
    direction TB
    s[Secrets<br/>TruffleHog]
    c[Code<br/>Semgrep]
    d[Dependencies<br/>npm audit]
    w[Workflows<br/>zizmor]
    i[Image<br/>hadolint, Trivy]
    m[Manifests<br/>kubeconform, Trivy, gator]
    t[Terraform<br/>validate, Trivy]
  end

  pr -->|merge to main| rel

  subgraph rel[Gate 2: release]
    direction TB
    b[Build once and scan<br/>read-only job] --> p[Publish the same file<br/>SBOM and signed attestation]
  end

  rel -->|digest| ghcr[(GHCR)]
  ghcr -->|same digest| ecr[(Amazon ECR)]
  ghcr --> k8s

  subgraph k8s[Gate 3: kind cluster]
    direction TB
    g[Gatekeeper<br/>six policies]
    psa[Pod Security<br/>restricted]
    pc[policy-controller<br/>signed by our workflow]
    a[Audit of what<br/>already runs]
  end

  night[Nightly rescan] -.-> ghcr
```

## Quick start

You need Linux on x86_64, Docker, GNU Make, Git, curl, jq and Node.js 26
(`nvm install 26 && nvm use`). Scanners, kind, kubectl and Helm are downloaded at pinned
versions. The first run downloads about 3 GB.

```sh
git clone https://github.com/dineTH2003-dev/devsecops-pipeline.git
cd devsecops-pipeline

make verify       # every check that a pull request runs, except the cluster
make test-gates   # prove that each check blocks a bad input
make run          # http://localhost:8080 (PORT=8081 for another port)
```

`make help` lists every command.

## Demo

About ten minutes on a fast connection. The cluster uses its own kubeconfig in
`.local/`, so these commands cannot reach any other cluster you have.

```sh
# 1. Create the cluster, install the controls and deploy the signed release.
make cluster-up

# 2. Unsafe workloads are refused, each by the policy that should refuse it.
make test-cluster

# 3. Only images built by this repository's release workflow may run.
make test-signatures

# 4. The audit finds a workload that is older than the policy it breaks.
make test-audit

# 5. See one refusal yourself: a container that runs as root.
export KUBECONFIG=.local/kubeconfig
.local/bin/kubectl --context kind-devsecops-demo apply -f tests/gates/manifests/bad/runs-as-root.yaml

# 6. What is running now, and what is wrong with it?
make cluster-report

# 7. Remove everything.
make cluster-down
```

## What each gate blocks

| Gate | Blocks | Test |
|---|---|---|
| Secrets | A credential anywhere in the Git history | `tests/gates/test-secrets.sh` |
| Code | Unsafe patterns, including request values in SQL | `tests/gates/test-code.sh` |
| Dependencies | High and critical npm advisories | `tests/gates/test-dependencies.sh` |
| Workflow files | Unpinned actions, script injection, dangerous triggers | `tests/gates/test-workflows.sh` |
| Container image | High and critical vulnerabilities with a fix, old base systems, unpinned images | `tests/gates/test-container.sh` |
| Manifests | Root, privilege, escalation, other registries, `latest`, missing limits | `tests/gates/test-manifests.sh` |
| Terraform | Insecure or invalid AWS configuration | `tests/gates/test-terraform.sh` |
| Accepted risks | Entries that expired or lack a reason or owner | `tests/gates/test-exceptions.sh` |
| Cluster | The same manifests, plus images we did not sign | `tests/cluster/` |

## Releasing

A merge that changes `app/` starts `release.yml`. It builds the image once, scans it,
pushes that same file to GHCR and attests it. Its summary shows the new digest. To deploy
it, replace the old digest in `k8s/deployment.yaml` and `tests/` in a pull request:

```sh
grep -rl 'shipping-quote@sha256:' k8s tests | xargs sed -i 's/shipping-quote@sha256:[0-9a-f]*/shipping-quote@sha256:NEW_DIGEST/'
```

Anyone can check where an image came from with a recent GitHub CLI:

```sh
gh attestation verify oci://ghcr.io/dineth2003-dev/shipping-quote@sha256:DIGEST \
  --repo dineTH2003-dev/devsecops-pipeline
```

## AWS

`infra/foundation` creates an encrypted state bucket, an ECR repository with immutable tags,
a $25 budget alert and a role that only the `aws-ecr` environment of this repository can
assume. The release workflow copies each image and its attestations to ECR with no stored
AWS key. It costs cents per month. EKS is not built yet.

You need the AWS CLI, and `infra/foundation/terraform.tfvars` made from the example file:

```sh
aws login --profile devsecops
make aws-foundation-plan    # shows the changes and saves the plan
make aws-foundation-apply   # applies exactly that plan
```

The first apply creates the state bucket with a local state file, then moves the state into
the bucket. The bucket is protected from deletion.

## Moving to another registry or cluster

- **Registry:** `REGISTRY` and `IMAGE` in `release.yml`, the image in
  `k8s/deployment.yaml` and `tests/`, `policies/constraints/allowed-registries.yaml` and
  `policies/trivy/registries.yaml`.
- **Cluster:** `scripts/cluster-up.sh` creates kind. The policies, `k8s/` and
  `cluster/image-policy.yaml` do not depend on kind.

## Known limits

- `main` accepts only pull requests with all ten checks green (`.github/rulesets/main.json`).
  Nobody can bypass this, but the owner can still change or remove the ruleset.
- Scanners find known problems. They do not replace review, and there is one maintainer.
- Semgrep's public rules and Trivy's database are downloaded at run time, so a check can
  start to fail without a change here.
- Dependabot updates npm, the Dockerfile and actions. Versions in `tools.env` and
  `cluster/versions.env` are updated by hand.
- On pull requests, GitHub's own **Trivy** comparison shows as neutral, because the nightly
  report exists only on `main`. The gate is the **Container image** check.
- zizmor runs offline, so that its job needs no token. Its online audits are not used.
- The SBOM lists operating system packages and the service. It does not list the
  libraries compiled into Node.js itself.
- The cluster is a one-node demo with one replica of each controller. The signature check
  needs to reach GHCR and Sigstore, and refuses images when it cannot.
- Signatures are checked in the `demo` namespace only.

## Documents

- [Threat model](docs/threat-model.md)
- [Runbook](docs/runbook.md)
- [Compliance table](docs/compliance.md)
- [GitHub settings checklist](docs/github-settings.md)
- [Accepted risks](exceptions/README.md)
- [Security policy](SECURITY.md)
