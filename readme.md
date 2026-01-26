# AKS Advanced Container Networking Services

## Enable Prometheus

When creating the cluster, use the `--enable-azure-monitor-metrics` argument to insstall the metrics add-on that scrapes [Prometheus metrics](https://learn.microsoft.com/en-us/azure/azure-monitor/containers/prometheus-metrics-scrape-default).

## Using Hubble

```powershell
# verify hubble relay is available
kubectl get deploy -n kube-system hubble-relay

# configure hubble client to use relay client certs
.\hubble-certs.ps1

# enable port forwarding (in another process window)
kubectl port-forward -n kube-system svc/hubble-relay --address 127.0.0.1 4245:443

# disable ALPN enforcement
$env:GRPC_ENFORCE_ALPN_ENABLED="false"

# run observe
hubble observe -f
```

To enable the Hubble UI:

> This is a WIP and does not currently function.

```powershell
# enable the UI through the cilium client
cilium hubble enable --ui --helm-release-name aks-managed-hubble
```

## Links
- [What is Advanced Container Networking Services?](https://learn.microsoft.com/en-us/azure/aks/advanced-container-networking-services-overview?tabs=cilium)
- [What is Container Network Observability?](https://learn.microsoft.com/en-us/azure/aks/container-network-observability-concepts?tabs=cilium)
- [What is Container Network Security?](https://learn.microsoft.com/en-us/azure/aks/container-network-security-concepts)