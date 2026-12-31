# devsecops-pipeline

A small demo service and a security pipeline that blocks
unsafe changes at the pull request, on `main` and in a Kubernetes cluster.

**Status: in development.** The service, its tests and the threat model exist.
The security gates do not exist yet. An AWS version (ECR and EKS) is planned later.

## Quick start

Needs Node.js 26 and GNU Make.

```sh
make verify   # types, tests, build, smoke test, npm audit
make run      # http://localhost:8080 (use PORT=8081 if 8080 is taken)

curl 'http://localhost:8080/healthz'
curl 'http://localhost:8080/quote?zone=regional&weightKg=2'
```

## Documents

- [Threat model](docs/threat-model.md)
- [GitHub settings checklist](docs/github-settings.md)
- [Security policy](SECURITY.md)
