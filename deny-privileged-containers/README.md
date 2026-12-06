# Deny privileged containers

Rejects any Pod where a container, init container or ephemeral container sets `securityContext.privileged: true`. A privileged container can see host devices and load kernel modules, so a compromise there is a compromise of the node.

## Files

| File | Purpose |
| --- | --- |
| `template.yaml` | ConstraintTemplate with the Rego logic |
| `constraint.yaml` | Constraint that enforces it on every namespace except `kube-system` and `gatekeeper-system` |
| `tests/deny/privileged-init-container.yaml` | Should be denied |
| `tests/deny/privileged-pod.yaml` | Should be denied |
| `tests/allow/unprivileged-pod.yaml` | Should be allowed |

## Try it

```bash
kubectl apply -f template.yaml
kubectl apply -f constraint.yaml   # retry if the CRD isn't ready yet

kubectl apply --dry-run=server -f tests/deny/privileged-init-container.yaml    # rejected
kubectl apply --dry-run=server -f tests/allow/unprivileged-pod.yaml  # admitted
```

To see existing workloads that would break, set `enforcementAction: dryrun` in `constraint.yaml` first and run `kubectl get k8sprivilegedcontainer -o yaml`.

Note that the allow tests are written to pass every policy in this repo, so they also set non-root users, resource limits and pinned image tags.
