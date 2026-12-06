# Require non-root containers

Rejects any Pod where a container doesn't run as non-root. `runAsNonRoot: true` can be set on the container or inherited from the pod's `securityContext`. It also blocks an explicit `runAsUser: 0`, since the kubelet only checks `runAsNonRoot` when the container starts and a manifest asking for UID 0 should fail at admission instead.

## Files

| File | Purpose |
| --- | --- |
| `template.yaml` | ConstraintTemplate with the Rego logic |
| `constraint.yaml` | Constraint that enforces it on every namespace except `kube-system` and `gatekeeper-system` |
| `tests/deny/no-security-context.yaml` | Should be denied |
| `tests/deny/run-as-non-root-false.yaml` | Should be denied |
| `tests/deny/run-as-user-0.yaml` | Should be denied |
| `tests/allow/non-root-pod.yaml` | Should be allowed |
| `tests/allow/pod-level-non-root.yaml` | Should be allowed |

## Try it

```bash
kubectl apply -f template.yaml
kubectl apply -f constraint.yaml   # retry if the CRD isn't ready yet

kubectl apply --dry-run=server -f tests/deny/no-security-context.yaml    # rejected
kubectl apply --dry-run=server -f tests/allow/non-root-pod.yaml  # admitted
```

To see existing workloads that would break, set `enforcementAction: dryrun` in `constraint.yaml` first and run `kubectl get k8srequirednonroot -o yaml`.

Note that the allow tests are written to pass every policy in this repo, so they also set non-root users, resource limits and pinned image tags.
