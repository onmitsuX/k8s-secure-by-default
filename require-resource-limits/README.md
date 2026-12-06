# Require resource limits

Rejects any Pod where a container or init container is missing a CPU or a memory limit. Ephemeral containers are skipped because Kubernetes doesn't let them set resources.

## Files

| File | Purpose |
| --- | --- |
| `template.yaml` | ConstraintTemplate with the Rego logic |
| `constraint.yaml` | Constraint that enforces it on every namespace except `kube-system` and `gatekeeper-system` |
| `tests/deny/missing-cpu-limit.yaml` | Should be denied |
| `tests/deny/no-limits-pod.yaml` | Should be denied |
| `tests/allow/with-limits-pod.yaml` | Should be allowed |

## Try it

```bash
kubectl apply -f template.yaml
kubectl apply -f constraint.yaml   # retry if the CRD isn't ready yet

kubectl apply --dry-run=server -f tests/deny/missing-cpu-limit.yaml    # rejected
kubectl apply --dry-run=server -f tests/allow/with-limits-pod.yaml  # admitted
```

To see existing workloads that would break, set `enforcementAction: dryrun` in `constraint.yaml` first and run `kubectl get k8srequireresourcelimits -o yaml`.

Note that the allow tests are written to pass every policy in this repo, so they also set non-root users, resource limits and pinned image tags.
