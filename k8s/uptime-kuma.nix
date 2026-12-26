{ kubenix, ... }:
let
  uptimeKumaChart = kubenix.lib.helm.fetch {
    repo = "https://helm.irsigler.cloud";
    chart = "uptime-kuma";
    version = "4.3.0";
    sha256 = "sha256-udX5tJGZ1agIXg85KM9O3W5gENQS3M4n0sUqveNlBiA=";
  };
in
{
  imports = with kubenix.modules; [
    k8s
    helm
  ];

  kubenix.project = "my-cluster";
  kubernetes.version = "1.37";

  kubernetes.resources.namespaces.uptime-kuma = { };

  kubernetes.customTypes = [
    {
      group = "gateway.networking.k8s.io";
      version = "v1";
      kind = "HTTPRoute";
      attrName = "httproutes";
    }
  ];

  kubernetes.helm.releases.uptime-kuma = {
    chart = uptimeKumaChart;
    namespace = "uptime-kuma";
    noHooks = true;
  };

  kubernetes.helm.releases.ll-uptime-kuma = {
    chart = uptimeKumaChart;
    namespace = "uptime-kuma";
    noHooks = true;
  };

  kubernetes.resources.httproutes.uptime-kuma = {
    metadata.namespace = "uptime-kuma";
    spec = {
      parentRefs = [
        {
          name = "public";
          namespace = "web";
          sectionName = "status";
        }
      ];
      hostnames = [ "status.maril.blue" ];
      rules = [
        {
          backendRefs = [
            {
              name = "uptime-kuma";
              port = 3001;
            }
          ];
        }
      ];
    };
  };

  kubernetes.resources.httproutes.ll-uptime-kuma = {
    metadata.namespace = "uptime-kuma";
    spec = {
      parentRefs = [
        {
          name = "public";
          namespace = "web";
          sectionName = "ll-status";
        }
        {
          name = "public";
          namespace = "web";
          sectionName = "ll-status-academy";
        }
      ];
      hostnames = [
        "ll-status.maril.blue"
        "status.lovelive-academy.com"
      ];
      rules = [
        {
          backendRefs = [
            {
              name = "ll-uptime-kuma";
              port = 3001;
            }
          ];
        }
      ];
    };
  };

  kubernetes.resources.httproutes.uptime-kuma-redirect = {
    metadata.namespace = "uptime-kuma";
    spec = {
      parentRefs = [
        {
          name = "public";
          namespace = "web";
          sectionName = "http";
        }
      ];
      hostnames = [
        "status.maril.blue"
        "ll-status.maril.blue"
        "status.lovelive-academy.com"
      ];
      rules = [
        {
          filters = [
            {
              type = "RequestRedirect";
              requestRedirect = {
                scheme = "https";
                statusCode = 301;
              };
            }
          ];
        }
      ];
    };
  };
}
