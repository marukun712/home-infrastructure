{ kubenix, ... }:
let
  gatewayChart = kubenix.lib.helm.fetch {
    chart = "gateway-helm";
    chartUrl = "oci://docker.io/envoyproxy/gateway-helm";
    version = "1.10.1";
    sha256 = "sha256-qJmKZwxnPMn8gnToo1Oqie/2ITSimuiy4DdOyY7jDGk=";
  };
in
{
  imports = with kubenix.modules; [
    k8s
    helm
  ];

  kubenix.project = "my-cluster";
  kubernetes.version = "1.37";

  kubernetes.resources.namespaces.envoy-gateway-system.metadata.labels = {
    "pod-security.kubernetes.io/enforce" = "privileged";
    "pod-security.kubernetes.io/audit" = "privileged";
    "pod-security.kubernetes.io/warn" = "privileged";
  };

  kubernetes.customTypes = [
    {
      group = "gateway.networking.k8s.io";
      version = "v1";
      kind = "GatewayClass";
      attrName = "gatewayclasses";
    }
    {
      group = "gateway.networking.k8s.io";
      version = "v1";
      kind = "Gateway";
      attrName = "gateways";
    }
    {
      group = "gateway.envoyproxy.io";
      version = "v1alpha1";
      kind = "EnvoyProxy";
      attrName = "envoyproxies";
    }
  ];

  kubernetes.helm.releases.envoy-gateway = {
    chart = gatewayChart;
    namespace = "envoy-gateway-system";
    overrideNamespace = false;
    includeCRDs = true;
  };

  kubernetes.resources.envoyproxies.host-network = {
    metadata.namespace = "envoy-gateway-system";
    spec.provider = {
      type = "Kubernetes";
      kubernetes = {
        envoyService.type = "ClusterIP";
        envoyDeployment = {
          strategy.type = "Recreate";
          patch = {
            type = "StrategicMerge";
            value.spec.template.spec = {
              hostNetwork = true;
              dnsPolicy = "ClusterFirstWithHostNet";
            };
          };
        };
      };
    };
  };

  kubernetes.resources.gatewayclasses.envoy = {
    spec = {
      controllerName = "gateway.envoyproxy.io/gatewayclass-controller";
      parametersRef = {
        group = "gateway.envoyproxy.io";
        kind = "EnvoyProxy";
        name = "host-network";
        namespace = "envoy-gateway-system";
      };
    };
  };

  kubernetes.resources.gateways.public = {
    metadata = {
      namespace = "web";
      annotations."cert-manager.io/cluster-issuer" = "letsencrypt";
    };
    spec = {
      gatewayClassName = "envoy";
      listeners = [
        {
          name = "http";
          protocol = "HTTP";
          port = 80;
          allowedRoutes.namespaces.from = "All";
        }
        {
          name = "tls";
          protocol = "TLS";
          port = 443;
          hostname = "syakechan.maril.blue";
          tls.mode = "Passthrough";
        }
        {
          name = "status";
          protocol = "HTTPS";
          port = 443;
          hostname = "status.maril.blue";
          tls = {
            mode = "Terminate";
            certificateRefs = [ { name = "status-tls"; } ];
          };
          allowedRoutes.namespaces.from = "All";
        }
        {
          name = "ll-status";
          protocol = "HTTPS";
          port = 443;
          hostname = "ll-status.maril.blue";
          tls = {
            mode = "Terminate";
            certificateRefs = [ { name = "ll-status-tls"; } ];
          };
          allowedRoutes.namespaces.from = "All";
        }
        {
          name = "ll-status-academy";
          protocol = "HTTPS";
          port = 443;
          hostname = "status.lovelive-academy.com";
          tls = {
            mode = "Terminate";
            certificateRefs = [ { name = "ll-status-tls"; } ];
          };
          allowedRoutes.namespaces.from = "All";
        }
        {
          name = "nijiiro";
          protocol = "HTTPS";
          port = 443;
          hostname = "nijiiro.maril.blue";
          tls = {
            mode = "Terminate";
            certificateRefs = [ { name = "nijiiro-tls"; } ];
          };
          allowedRoutes.namespaces.from = "All";
        }
      ];
    };
  };
}
