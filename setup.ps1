$group = "rg-aks-acns"
$cluster = "acnscluster"
$monitor = "acns-monitor"
$grafana = "acns-grafana"

# create the group
az group create --name $group --location eastus2

# create an azure monitor workspace
$monitorId = az monitor account create -n $monitor -g $group -o tsv --query id

# create managed grafana instance
$grafanaId = az grafana create -n $grafana -g $group -o tsv --query id

# create the cluster
az aks create -g $group -n $cluster `
    -c 2 `
    --max-pods 250 `
    --network-plugin azure `
    --network-plugin-mode overlay `
    --network-dataplane cilium `
    --pod-cidr 192.168.0.0/16 `
    --enable-azure-monitor-metrics `
    --azure-monitor-workspace-resource-id $monitorId `
    --grafana-resource-id $grafanaId `
    --enable-acns

# get the credentials
az aks get-credentials -g $group -n $cluster --overwrite-existing