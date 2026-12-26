{ kubenix, ... }:
{
  imports = with kubenix.modules; [
    k8s
  ];

  kubenix.project = "my-cluster";
  kubernetes.version = "1.37";

  kubernetes.resources.namespaces.mikopbx.metadata.labels = {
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

  kubernetes.resources.persistentVolumeClaims.mikopbx-cf = {
    metadata.namespace = "mikopbx";
    spec = {
      accessModes = [ "ReadWriteOnce" ];
      resources.requests.storage = "10Gi";
    };
  };

  kubernetes.resources.persistentVolumeClaims.mikopbx-storage = {
    metadata.namespace = "mikopbx";
    spec = {
      accessModes = [ "ReadWriteOnce" ];
      resources.requests.storage = "50Gi";
    };
  };

  kubernetes.resources.deployments.mikopbx = {
    metadata.namespace = "mikopbx";
    spec = {
      replicas = 1;
      strategy.type = "Recreate";
      selector.matchLabels.app = "mikopbx";
      template = {
        metadata.labels.app = "mikopbx";
        spec = {
          hostNetwork = true;
          dnsPolicy = "ClusterFirstWithHostNet";
          containers.mikopbx = {
            image = "ghcr.io/mikopbx/mikopbx:2026.11.1";
            command = [ "/sbin/docker-entrypoint" ];
            tty = true;
            ports = [
              {
                name = "http";
                containerPort = 80;
              }
              {
                name = "https";
                containerPort = 443;
              }
              {
                name = "sip";
                containerPort = 5060;
                protocol = "UDP";
              }
              {
                name = "sip-tls";
                containerPort = 5061;
              }
            ];
            volumeMounts = [
              {
                name = "cf";
                mountPath = "/cf";
              }
              {
                name = "storage";
                mountPath = "/storage";
              }
            ];
          };
          volumes = [
            {
              name = "cf";
              persistentVolumeClaim.claimName = "mikopbx-cf";
            }
            {
              name = "storage";
              persistentVolumeClaim.claimName = "mikopbx-storage";
            }
          ];
        };
      };
    };
  };

  kubernetes.resources.services.mikopbx = {
    metadata.namespace = "mikopbx";
    spec = {
      selector.app = "mikopbx";
      ports = [
        {
          name = "http";
          port = 80;
          targetPort = 80;
        }
        {
          name = "https";
          port = 443;
          targetPort = 443;
        }
      ];
    };
  };

  kubernetes.resources.networkresources.mikopbx = {
    metadata.namespace = "mikopbx";
    spec = {
      networkRouterRef = {
        name = "cluster";
        namespace = "netbird";
      };
      serviceRef.name = "mikopbx";
      groups = [ { name = "kubernetes-services"; } ];
    };
  };
}
