# kube-bench

Runs [kube-bench](https://github.com/aquasecurity/kube-bench) as a one-off Job to check a cluster against the CIS Kubernetes Benchmark.

The job needs `hostPID` and a privileged container to read node configuration, so it would be blocked by the policies in this repo. That's why it runs in `kube-system`, which the constraints exclude.

## Run it

```bash
kubectl apply -f kube-bench.yaml
kubectl wait --for=condition=complete job/kube-bench -n kube-system --timeout=180s
kubectl logs job/kube-bench -n kube-system > kube-bench-report.txt
kubectl delete -f kube-bench.yaml
```

The report is specific to your cluster, so it's gitignored. On managed clusters (AKS, EKS, GKE) most control plane checks report as not applicable because the provider runs the control plane. The worker node sections are the ones to read.
