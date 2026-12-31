# Runbook

What to do when the pipeline finds something. Never switch a check off to get past
it. The only exception process is in [exceptions/](../exceptions/README.md).

## A secret was leaked

Signs: the **Secrets** check fails, GitHub sends a secret scanning alert, or push
protection refuses a push.

1. **Revoke the credential now**, at the service that issued it. Do this before
   anything else: deleting the commit does not help, because it may have been copied.
2. Issue a replacement and store it outside Git.
3. Read that service's access logs from the time of the commit onwards. Treat any use
   you do not recognise as an incident.
4. Remove the value from the code. If the commit is only on your branch, recreate the
   branch without it. If it reached `main`, the history scan keeps failing until the
   history is rewritten, which needs the owner's decision.
5. Write down how it got there and what would have stopped it.

If push protection refused the push, the secret never reached GitHub. Remove it from
the commit. Revoke it as well if it was shared anywhere else.

## A critical vulnerability was found

Signs: **Dependencies** or **Container image** fails, or the nightly **scheduled**
workflow fails for the deployed image.

1. Open the failed job and note the identifier, package and fixed version.
2. Fix it:
   - **npm package:** update it in `app/`, then commit the new lockfile.
     `min-release-age` refuses versions less than 7 days old. For an urgent security
     fix, review the release, then run
     `npm install --min-release-age=0 <package>@<version>` once. Do not change `.npmrc`.
   - **Base image:** put the new tag and digest in `app/Dockerfile`.
3. Run `make verify`, open a pull request and merge it. `release.yml` publishes a new image.
4. Copy the new digest from the release summary into `k8s/deployment.yaml` and the
   samples in `tests/`, in a second pull request.
5. If no usable fix exists yet, decide whether we are affected. If the risk is
   acceptable, add an exception. If not, stop the service.

## A deployment was blocked

The error names the control that refused it.

| Message contains | Refused by | What to do |
|---|---|---|
| `validation.gatekeeper.sh` and `[policy-name]` | A policy in `policies/constraints/` | Fix the manifest. `make scan-manifests` shows the same error locally |
| `violates PodSecurity "restricted` | Pod Security Admission | Add the settings that the message lists |
| `policy.sigstore.dev` and `failed policy` | Signature check | Deploy a digest from a `release.yml` run on `main` |
| `must be an image digest` | Signature check | Use `image@sha256:...`, not a tag |
| `failed calling webhook` | The control itself is down | See below |

If a control is down, new workloads are refused on purpose. Running ones continue.
Check its Pods:

```sh
export KUBECONFIG=.local/kubeconfig
.local/bin/kubectl --context kind-devsecops-demo -n gatekeeper-system get pods
.local/bin/kubectl --context kind-devsecops-demo -n cosign-system get pods
```

The signature check needs to reach GHCR and Sigstore. For the demo cluster, the
quickest repair is `make cluster-down cluster-up`.

## A scanner is broken

Signs: a check fails with a crash, a download error or a timeout, not a finding.

1. Read the log. Scripts exit with 2 for their own errors, such as a missing file.
2. If it is a network error, run the job again.
3. Run the same `make` target locally. If it fails there too, the cause is a change in
   the repository or in what the scanner downloads: Semgrep rules, Trivy's database or
   Trivy's checks.
4. To update a scanner, change its version and digest in `tools.env`, then run
   `make verify test-gates`. The gate tests show whether it still blocks what it should.
5. If the outage lasts, wait. An urgent change that cannot wait is the owner's decision,
   and must be recorded in the pull request.
