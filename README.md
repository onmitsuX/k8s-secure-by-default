# k8s-secure-by-default

[![policy-tests](https://github.com/onmitsuX/k8s-secure-by-default/actions/workflows/policy-tests.yml/badge.svg)](https://github.com/onmitsuX/k8s-secure-by-default/actions/workflows/policy-tests.yml)

OPA Gatekeeper admission policies that block common insecure workloads before they reach a cluster. I built these after hardening AKS clusters at a previous job, where we needed guardrails that worked for every team without hand-reviewing every manifest.

Every policy ships with manifests that must be denied and manifests that must be allowed. CI spins up a kind cluster, installs Gatekeeper, applies all the policies and runs every test manifest through a server-side dry run, so a broken policy fails the build.

## Policies

| Policy | Blocks | Why |
| --- | --- | --- |
| [deny-privileged-containers](deny-privileged-containers/) | `privileged: true` in any container, init container or ephemeral container | A privileged container is effectively root on the node |
| [require-non-root](require-non-root/) | Containers without `runAsNonRoot: true`, and anything running as UID 0 | Limits damage from a container breakout |
| [require-resource-limits](require-resource-limits/) | Containers missing a CPU or memory limit | One runaway pod shouldn't starve the node |
| [disallow-latest-image](disallow-latest-image/) | `:latest` tags and images with no tag at all | You can't tell what's running or roll back cleanly |
| [enforce-tls-service](enforce-tls-service/) | LoadBalancer services without an ACM certificate annotation | Keeps internet-facing services on TLS |

All constraints skip `kube-system` and `gatekeeper-system` so cluster components keep working.

A few things I tightened after the first version:

- The container policies originally only checked `spec.containers`. A privileged init container walked straight past them, so they now check init and ephemeral containers too.
- `disallow-latest-image` only caught a literal `:latest`. An image with no tag pulls latest as well, so that's blocked now. It also ignores registry ports, so `registry:5000/app` isn't mistaken for a tagged image.
- `require-non-root` accepts `runAsNonRoot` set at the pod level, which is how most teams actually write it.

## Layout

```
<policy>/
  template.yaml        ConstraintTemplate with the Rego logic
  constraint.yaml      Constraint that turns it on
  tests/deny/*.yaml    must be rejected by this policy
  tests/allow/*.yaml   must be admitted with every policy active
scripts/test-policies.sh
kube-bench/            CIS benchmark job for auditing a cluster
```

## Running the tests locally

You need Docker, [kind](https://kind.sigs.k8s.io/), kubectl and Helm.

```bash
kind create cluster --name policy-tests
helm repo add gatekeeper https://open-policy-agent.github.io/gatekeeper/charts
helm install gatekeeper gatekeeper/gatekeeper -n gatekeeper-system --create-namespace --wait
./scripts/test-policies.sh
```

The script prints PASS or FAIL for each manifest and exits non-zero if anything is off.

## Using a policy on a real cluster

```bash
kubectl apply -f require-non-root/template.yaml
kubectl apply -f require-non-root/constraint.yaml
```

On an existing cluster, start with `enforcementAction: dryrun` in the constraint spec and check `kubectl get k8srequirednonroot -o yaml` for violations before you switch to enforcing. Otherwise you find out which workloads break at the next deploy.

## Auditing with kube-bench

[kube-bench/](kube-bench/) runs Aqua's kube-bench as a one-off job against the CIS Kubernetes Benchmark. See its README for how to run it and read the results.

## References

- [OPA Gatekeeper docs](https://open-policy-agent.github.io/gatekeeper/website/docs/)
- [CIS Kubernetes Benchmark](https://www.cisecurity.org/benchmark/kubernetes)
- [NIST SP 800-190, Application Container Security Guide](https://csrc.nist.gov/pubs/sp/800/190/final)
