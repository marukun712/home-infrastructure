{ kubenix, ... }:
let
  grafanaChart = kubenix.lib.helm.fetch {
    repo = "https://grafana.github.io/helm-charts";
    chart = "grafana";
    version = "10.5.15";
    sha256 = "sha256-Mu0AEXTV5xU9zMrmFkHWJRQyOrmDSZeMwKMXEpS7Gy8=";
  };
in
{
  imports = with kubenix.modules; [
    k8s
    helm
  ];

  kubenix.project = "my-cluster";
  kubernetes.version = "1.37";

  kubernetes.customTypes = [
    {
      group = "netbird.io";
      version = "v1alpha1";
      kind = "NetworkResource";
      attrName = "networkresources";
    }
  ];

  kubernetes.helm.releases.grafana = {
    chart = grafanaChart;
    namespace = "monitoring";
    noHooks = true;
    values = {
      persistence = {
        enabled = true;
        size = "10Gi";
      };
      initChownData.enabled = false;
      admin.existingSecret = "grafana-admin";
      datasources."datasources.yaml" = {
        apiVersion = 1;
        deleteDatasources = [
          {
            name = "Prometheus";
            orgId = 1;
          }
        ];
        datasources = [
          {
            name = "Prometheus";
            uid = "prometheus";
            type = "prometheus";
            access = "proxy";
            url = "http://prometheus-server.monitoring.svc.cluster.local";
            isDefault = true;
          }
        ];
      };
    };
  };

  kubernetes.resources.networkresources.grafana = {
    metadata.namespace = "monitoring";
    spec = {
      networkRouterRef = {
        name = "cluster";
        namespace = "netbird";
      };
      serviceRef.name = "grafana";
      groups = [ { name = "kubernetes-services"; } ];
    };
  };
}
