# Disallow the latest tag

Rejects images tagged `:latest` and images with no tag at all, which pull latest anyway. Only the last path segment is checked for a tag, so a registry port like `registry.example.com:5000/app` still counts as untagged. Digest-pinned images (`app@sha256:...`) are allowed.

## Files

| File | Purpose |
| --- | --- |
| `template.yaml` | ConstraintTemplate with the Rego logic |
| `constraint.yaml` | Constraint that enforces it on every namespace except `kube-system` and `gatekeeper-system` |
| `tests/deny/latest-tag-pod.yaml` | Should be denied |
| `tests/deny/untagged-image-pod.yaml` | Should be denied |
| `tests/allow/versioned-image-pod.yaml` | Should be allowed |

## Try it

```bash
kubectl apply -f template.yaml
kubectl apply -f constraint.yaml   # retry if the CRD isn't ready yet

kubectl apply --dry-run=server -f tests/deny/latest-tag-pod.yaml    # rejected
kubectl apply --dry-run=server -f tests/allow/versioned-image-pod.yaml  # admitted
```

To see existing workloads that would break, set `enforcementAction: dryrun` in `constraint.yaml` first and run `kubectl get k8sdisallowlatestimage -o yaml`.

Note that the allow tests are written to pass every policy in this repo, so they also set non-root users, resource limits and pinned image tags.
