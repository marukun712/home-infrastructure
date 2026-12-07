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
      group = "gateway.networking.k8s.io";
      version = "v1";
      kind = "HTTPRoute";
      attrName = "httproutes";
    }
    {
      group = "gateway.networking.k8s.io";
      version = "v1";
      kind = "TLSRoute";
      attrName = "tlsroutes";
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
        useListenerPortAsContainerPort = true;
        envoyService.type = "ClusterIP";
        envoyDeployment = {
          container.securityContext.capabilities.add = [ "NET_BIND_SERVICE" ];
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
    metadata.namespace = "web";
    spec = {
      gatewayClassName = "envoy";
      listeners = [
        {
          name = "http";
          protocol = "HTTP";
          port = 80;
        }
        {
          name = "tls";
          protocol = "TLS";
          port = 443;
          tls.mode = "Passthrough";
        }
      ];
    };
  };

  kubernetes.resources.httproutes.caddy = {
    metadata.namespace = "web";
    spec = {
      parentRefs = [
        {
          name = "public";
          sectionName = "http";
        }
      ];
      hostnames = [ "syakechan.maril.blue" ];
      rules = [
        {
          backendRefs = [
            {
              name = "caddy";
              port = 80;
            }
          ];
        }
      ];
    };
  };

  kubernetes.resources.tlsroutes.caddy = {
    metadata.namespace = "web";
    spec = {
      parentRefs = [
        {
          name = "public";
          sectionName = "tls";
        }
      ];
      hostnames = [ "syakechan.maril.blue" ];
      rules = [
        {
          backendRefs = [
            {
              name = "caddy";
              port = 443;
            }
          ];
        }
      ];
    };
  };
}
