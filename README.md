# Experiment X: GitOps with Argo CD

This project demonstrates automated configuration drift detection and self-healing in a local Kubernetes kind cluster.

## Cluster

- Cluster name: `exp10-gitops`
- kubectl context: `kind-exp10-gitops`
- Argo CD namespace: `argocd`
- Application namespace: `exp10`
- Git repository: <https://github.com/shivamkr27/exp10-gitops>

## Reproduce

```powershell
kind create cluster --name exp10-gitops
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.2.0/manifests/install.yaml
kubectl wait --for=condition=Available deployment --all -n argocd --timeout=300s
kubectl apply -f argo/application.yaml
kubectl -n argocd get application exp10-gitops-app
```

## Demonstration

1. Verify 3 replicas.
2. Run `kubectl -n exp10 scale deployment/gitops-nginx --replicas=1`.
3. Observe Argo CD mark the application OutOfSync and return the deployment to 3 replicas.
4. Change `spec.replicas` from 3 to 5 in `manifests/deployment.yaml`, commit, and push.
5. Verify 5 replicas.
6. Revert `spec.replicas` to 3, commit, and push.
7. Verify the final 3-replica state.
