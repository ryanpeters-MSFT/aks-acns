$group = "rg-aks-acns"
$location = "eastus2"
$cluster = "acnscluster"
$monitor = "acns-monitor"
$logs = "acns-logs"
$grafana = "acns-grafana"

# create the group
az group create --name $group --location $location

# create an azure monitor workspace
$monitorId = az monitor account create -n $monitor -g $group -o tsv --query id

# create a log analytics workspace
$logsId = az monitor log-analytics workspace create -n $logs -g $group -l $location -o tsv --query id

# create managed grafana instance
$grafanaId = az grafana create -n $grafana -g $group -o tsv --query id

# create the cluster
az aks create -g $group -n $cluster `
    -k 1.35 `
    -c 2 `
    --max-pods 250 `
    --network-plugin azure `
    --network-plugin-mode overlay `
    --network-dataplane cilium `
    --pod-cidr 192.168.0.0/16 `
    --enable-azure-monitor-metrics `
    --azure-monitor-workspace-resource-id $monitorId `
    --grafana-resource-id $grafanaId `
    --enable-addons monitoring `
    --workspace-resource-id $logsId `
    --enable-container-network-logs `
    --acns-advanced-networkpolicies L7 `
    --enable-acns

# get the credentials
az aks get-credentials -g $group -n $cluster --overwrite-existing

# collect container network logs
kubectl apply -f .\container-network-log.yaml
