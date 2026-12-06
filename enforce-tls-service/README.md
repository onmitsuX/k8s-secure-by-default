# Require TLS on LoadBalancer services

Rejects any `type: LoadBalancer` Service that doesn't set the `service.beta.kubernetes.io/aws-load-balancer-ssl-cert` annotation. That annotation is AWS-specific. On AKS or GKE you'd swap it for that provider's equivalent, or require an Ingress with TLS instead.

## Files

| File | Purpose |
| --- | --- |
| `template.yaml` | ConstraintTemplate with the Rego logic |
| `constraint.yaml` | Constraint that enforces it on every namespace except `kube-system` and `gatekeeper-system` |
| `tests/deny/insecure-service.yaml` | Should be denied |
| `tests/allow/clusterip-service.yaml` | Should be allowed |
| `tests/allow/secure-service.yaml` | Should be allowed |

## Try it

```bash
kubectl apply -f template.yaml
kubectl apply -f constraint.yaml   # retry if the CRD isn't ready yet

kubectl apply --dry-run=server -f tests/deny/insecure-service.yaml    # rejected
kubectl apply --dry-run=server -f tests/allow/clusterip-service.yaml  # admitted
```

To see existing workloads that would break, set `enforcementAction: dryrun` in `constraint.yaml` first and run `kubectl get k8srequiretlsservice -o yaml`.

Note that the allow tests are written to pass every policy in this repo, so they also set non-root users, resource limits and pinned image tags.
