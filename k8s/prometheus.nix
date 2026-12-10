{
  kubenix,
  lib,
  config,
  ...
}:
let
  prometheusChart = kubenix.lib.helm.fetch {
    repo = "https://prometheus-community.github.io/helm-charts";
    chart = "prometheus";
    version = "29.47.2";
    sha256 = "sha256-6ro1K+ryqrNyo4uq2BQJ/BMVVfSsDSHRuWd5/dZ1gr4=";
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

  # https://github.com/hall/kubenix/issues/97
  kubernetes.resources.deployments.prometheus-server.spec.template.spec.containers.prometheus-server.ports =
    lib.mkForce [
      {
        containerPort = 9090;
        protocol = "TCP";
      }
    ];

  kubernetes.helm.releases.prometheus = {
    chart = prometheusChart;
    namespace = "monitoring";
    values = {
      server.persistentVolume.size = "20Gi";
      extraScrapeConfigs = ''
        - job_name: snmp-ix
          metrics_path: /snmp
          params:
            auth: [syakechan_v2]
            module: [ix]
          static_configs:
            - targets:
                - 192.168.99.11
                - 192.168.99.12
          relabel_configs:
            - source_labels: [__address__]
              target_label: __param_target
            - source_labels: [__param_target]
              target_label: instance
            - target_label: __address__
              replacement: snmp-exporter.monitoring.svc.cluster.local:9116

        - job_name: snmp-procurve
          metrics_path: /snmp
          params:
            auth: [syakechan_v2]
            module: [procurve]
          static_configs:
            - targets:
                - 192.168.99.1
          relabel_configs:
            - source_labels: [__address__]
              target_label: __param_target
            - source_labels: [__param_target]
              target_label: instance
            - target_label: __address__
              replacement: snmp-exporter.monitoring.svc.cluster.local:9116

        - job_name: sflow-rt-counters
          scrape_interval: 15s
          metrics_path: /prometheus/metrics/ALL/ALL/txt
          static_configs:
            - targets:
                - sflow-rt.monitoring.svc.cluster.local:8008

        - job_name: sflow-rt-flows
          scrape_interval: 15s
          metrics_path: /app/prometheus/scripts/export.js/flows/ALL/txt
          params:
            metric: [sflow_ip_src_dst_bps]
            key: [ipsource, ipdestination]
            value: [bytes]
            scale: ["8"]
          static_configs:
            - targets:
                - sflow-rt.monitoring.svc.cluster.local:8008
      '';
    };
  };

  kubernetes.resources.networkresources.prometheus-server = {
    metadata.namespace = "monitoring";
    spec = {
      networkRouterRef = {
        name = "cluster";
        namespace = "netbird";
      };
      serviceRef.name = "prometheus-server";
      groups = [ { name = "kubernetes-services"; } ];
    };
  };
}
