{ kubenix, ... }:
{
  imports = with kubenix.modules; [
    k8s
  ];

  kubenix.project = "my-cluster";
  kubernetes.version = "1.37";

  kubernetes.resources.namespaces.rustpbx.metadata.labels = {
    "pod-security.kubernetes.io/enforce" = "privileged";
    "pod-security.kubernetes.io/audit" = "privileged";
    "pod-security.kubernetes.io/warn" = "privileged";
  };

  kubernetes.customTypes = [
    {
      group = "netbird.io";
      version = "v1alpha1";
      kind = "NetworkResource";
      attrName = "networkresources";
    }
  ];

  kubernetes.resources.configMaps.rustpbx = {
    metadata.namespace = "rustpbx";
    data."config.toml" = ''
      http_addr = "0.0.0.0:8080"
      database_url = "sqlite:///app/data/rustpbx.sqlite3"
      external_ip = "160.236.116.21"
      rtp_start_port = 10000
      rtp_end_port = 10800

      [console]
      base_path = "/console"
      allow_registration = false

      [proxy]
      addr = "10.10.0.2"
      udp_port = 5060
      tcp_port = 5060
      realms = ["sip.maril.blue"]
      modules = ["acl", "auth", "registrar", "call"]
      addons = []
      media_proxy = "all"
      generated_db = true
      ensure_user = true

      [[proxy.user_backends]]
      type = "extension"
    '';
  };

  kubernetes.resources.persistentVolumeClaims.rustpbx-data = {
    metadata.namespace = "rustpbx";
    spec = {
      accessModes = [ "ReadWriteOnce" ];
      resources.requests.storage = "1Gi";
    };
  };

  kubernetes.resources.deployments.rustpbx = {
    metadata.namespace = "rustpbx";
    spec = {
      replicas = 1;
      strategy.type = "Recreate";
      selector.matchLabels.app = "rustpbx";
      template = {
        metadata.labels.app = "rustpbx";
        spec = {
          hostNetwork = true;
          dnsPolicy = "ClusterFirstWithHostNet";
          containers.rustpbx = {
            image = "ghcr.io/restsend/rustpbx:latest@sha256:c98d32e2b603fd0b0b5a4942d27f78ea6b6d17272055fb5435891c7c2b455e4c";
            args = [
              "--conf"
              "/etc/rustpbx/config.toml"
            ];
            ports = [
              {
                name = "http";
                containerPort = 8080;
              }
              {
                name = "sip";
                containerPort = 5060;
                protocol = "UDP";
              }
              {
                name = "sip-tcp";
                containerPort = 5060;
              }
            ];
            volumeMounts = [
              {
                name = "config";
                mountPath = "/etc/rustpbx";
              }
              {
                name = "data";
                mountPath = "/app/data";
              }
            ];
          };
          volumes = [
            {
              name = "config";
              configMap.name = "rustpbx";
            }
            {
              name = "data";
              persistentVolumeClaim.claimName = "rustpbx-data";
            }
          ];
        };
      };
    };
  };

  kubernetes.resources.services.rustpbx = {
    metadata.namespace = "rustpbx";
    spec = {
      selector.app = "rustpbx";
      ports = [
        {
          name = "http";
          port = 80;
          targetPort = 8080;
        }
      ];
    };
  };

  kubernetes.resources.networkresources.rustpbx = {
    metadata.namespace = "rustpbx";
    spec = {
      networkRouterRef = {
        name = "cluster";
        namespace = "netbird";
      };
      serviceRef.name = "rustpbx";
      groups = [ { name = "kubernetes-services"; } ];
    };
  };
}
