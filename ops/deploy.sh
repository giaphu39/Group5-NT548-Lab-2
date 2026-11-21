
#!/usr/bin/env bash
set -euo pipefail

image_tag="${1:?Provide the image tag built by Jenkins}"
cluster=nt548
namespace=nt548-lab2
context="kind-$cluster"

kind load docker-image "nt548/catalog:$image_tag" "nt548/gateway:$image_tag" --name "$cluster"
kubectl --context "$context" apply -f k8s/namespace.yaml

# Set the commit tag before the first apply so Kubernetes never sees a placeholder image.
for service in catalog gateway; do
    kubectl set image --local -f "k8s/$service.yaml" "$service=nt548/$service:$image_tag" -o yaml |
        kubectl --context "$context" --namespace "$namespace" apply -f -
    kubectl --context "$context" --namespace "$namespace" apply -f "k8s/$service-service.yaml"
    kubectl --context "$context" --namespace "$namespace" rollout status "deployment/$service" --timeout=180s
done
