{ kubenix, ... }:
let
  gatewayChart = kubenix.lib.helm.fetch {
    chart = "gateway-helm";
    chartUrl = "oci://docker.io/envoyproxy/gateway-helm";
    version = "1.10.0";
    sha256 = "sha256-y6fx1Q9FgO6UUAY245XGKoPkn4Acmg6bGPFbFfu1g4o=";
  };
in
{
  imports = with kubenix.modules; [
    k8s
    helm
  ];

  kubenix.project = "my-cluster";
  kubernetes.version = "1.37";

  kubernetes.resources.namespaces.envoy-gateway-system = { };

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

  kubernetes.resources.envoyproxies.node-port = {
    metadata.namespace = "envoy-gateway-system";
    spec.provider = {
      type = "Kubernetes";
      kubernetes.envoyService = {
        type = "NodePort";
        patch = {
          type = "StrategicMerge";
          value.spec = {
            ports = [
              {
                port = 80;
                nodePort = 30080;
              }
              {
                port = 443;
                nodePort = 30443;
              }
            ];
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
        name = "node-port";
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
      ];
    };
  };
}
