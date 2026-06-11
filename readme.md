# AKS Advanced Container Networking Services

## Enable Prometheus

When creating the cluster, use the `--enable-azure-monitor-metrics` argument to install the metrics add-on that scrapes [Prometheus metrics](https://learn.microsoft.com/en-us/azure/azure-monitor/containers/prometheus-metrics-scrape-default).

## Enable Container Insights and Network Logs

The setup script enables Container Insights with the `monitoring` add-on and stores those logs in a Log Analytics workspace. It also enables ACNS container network logs and applies `container-network-log.yaml` so flow logs are collected into the `ContainerNetworkLogs` table.

The sample `ContainerNetworkLog` captures all supported protocols and verdicts by explicitly filtering `tcp`, `udp`, and `dns` traffic with `forwarded` and `dropped` verdicts. Narrow the filters before using this in a busy or production cluster to control ingestion volume and cost.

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

## Hubble CLI Examples

The following examples were validated against `hubble observe --help`. They assume `workload.yaml` has been applied and the `hello-world` service is running in the `default` namespace.

```powershell
# verify client config and relay connectivity
hubble config view
hubble status

# generate traffic to the hello-world load balancer
$ip = kubectl get svc hello-world -o jsonpath="{.status.loadBalancer.ingress[0].ip}"
Invoke-WebRequest "http://$ip"

# follow all flows
hubble observe --follow

# show the most recent flows from the Hubble buffer
hubble observe --last 20

# show all flows related to the default namespace
hubble observe --namespace default

# follow flows related to the hello-world pods by label
hubble observe --follow --label app=hello-world

# follow traffic to the hello-world backend pods
hubble observe --follow --to-label app=hello-world --port 80

# follow traffic to port 80
hubble observe --follow --port 80

# show traffic from outside the cluster to the workload
hubble observe --follow --from-label reserved:world --to-label app=hello-world

# show dropped traffic for troubleshooting
hubble observe --follow --verdict DROPPED

# show HTTP flows when L7 visibility is available
hubble observe --follow --protocol http --http-method GET --to-label app=hello-world

# show DNS flows when DNS visibility is available
hubble observe --follow --protocol dns

# output JSON for scripting or saving samples
hubble observe --last 10 --output json
```

Useful filters from the help include `--from-namespace`, `--to-namespace`, `--from-pod`, `--to-pod`, `--from-service`, `--to-service`, `--from-ip`, `--to-ip`, `--protocol`, `--verdict`, `--traffic-direction`, `--http-method`, `--http-path`, and `--http-status`.

HTTP and DNS fields depend on the traffic being visible to Cilium L7 or DNS inspection. You can still use the L3/L4 filters, such as namespace, label, service, IP, port, and verdict, without those fields being populated.

For requests to the public `LoadBalancer` endpoint, `--to-service default/hello-world` might not show data because Hubble observes the flow after service translation, when the destination is a backend pod instead of the service ClusterIP. Use `--to-label app=hello-world --port 80` or `--from-label reserved:world --to-label app=hello-world` for the public endpoint path.

## DNS Visibility

Apply `dns-visibility-policy.yaml` to enable DNS L7 visibility for test pods labeled `app=dns-test`:

```powershell
kubectl apply -f .\dns-visibility-policy.yaml
```

Watch DNS flows in Hubble:

```powershell
hubble observe --follow --protocol dns
```

In another terminal, generate DNS traffic from a matching pod:

```powershell
kubectl run dns-test --rm -it --restart=Never --image=busybox:1.36 --labels app=dns-test -- nslookup kubernetes.default.svc.cluster.local
```

Example `nslookup` output:

```text
Server:         10.0.0.10
Address:        10.0.0.10:53

Name:   kubernetes.default.svc.cluster.local
Address: 10.0.0.1
```

Example Hubble output:

```text
dns-request proxy FORWARDED (DNS Query kubernetes.default.svc.cluster.local. AAAA)
dns-request proxy FORWARDED (DNS Query kubernetes.default.svc.cluster.local. A)
dns-response proxy FORWARDED (DNS Answer  TTL: 4294967295 (Proxy kubernetes.default.svc.cluster.local. AAAA))
dns-response proxy FORWARDED (DNS Answer "10.0.0.1" TTL: 30 (Proxy kubernetes.default.svc.cluster.local. A))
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