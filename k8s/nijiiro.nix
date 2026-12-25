{ kubenix, ... }:
{
  imports = with kubenix.modules; [
    k8s
  ];

  kubenix.project = "my-cluster";
  kubernetes.version = "1.37";

  kubernetes.resources.namespaces.nijiiro = { };

  kubernetes.customTypes = [
    {
      group = "gateway.networking.k8s.io";
      version = "v1";
      kind = "HTTPRoute";
      attrName = "httproutes";
    }
  ];

  kubernetes.resources.persistentVolumeClaims.nijiiro-data = {
    metadata.namespace = "nijiiro";
    spec = {
      accessModes = [ "ReadWriteOnce" ];
      resources.requests.storage = "10Gi";
    };
  };

  kubernetes.resources.deployments.nijiiro = {
    metadata.namespace = "nijiiro";
    spec = {
      replicas = 1;
      strategy.type = "Recreate";
      selector.matchLabels.app = "nijiiro";
      template = {
        metadata.labels.app = "nijiiro";
        spec = {
          securityContext.fsGroup = 1000;
          containers.nijiiro = {
            image = "ghcr.io/marukun712/nijiiro:main";
            imagePullPolicy = "Always";
            ports = [
              {
                name = "http";
                containerPort = 8080;
              }
            ];
            env = {
              REPO_DID.value = "did:web:nijiiro.maril.blue";
              REPO_HANDLE.value = "nijiiro.maril.blue";
              PDS_URL.value = "https://nijiiro.maril.blue";
              REPO_SIGNING_KEY.valueFrom.secretKeyRef = {
                name = "nijiiro";
                key = "REPO_SIGNING_KEY";
              };
              ADMIN_PASSWORD.valueFrom.secretKeyRef = {
                name = "nijiiro";
                key = "ADMIN_PASSWORD";
              };
            };
            readinessProbe.httpGet = {
              path = "/xrpc/_health";
              port = "http";
            };
            livenessProbe.httpGet = {
              path = "/xrpc/_health";
              port = "http";
            };
            volumeMounts = [
              {
                name = "data";
                mountPath = "/data";
              }
            ];
          };
          volumes = [
            {
              name = "data";
              persistentVolumeClaim.claimName = "nijiiro-data";
            }
          ];
        };
      };
    };
  };

  kubernetes.resources.services.nijiiro = {
    metadata.namespace = "nijiiro";
    spec = {
      selector.app = "nijiiro";
      ports = [
        {
          name = "http";
          port = 8080;
          targetPort = "http";
        }
      ];
    };
  };

  kubernetes.resources.httproutes.nijiiro = {
    metadata.namespace = "nijiiro";
    spec = {
      parentRefs = [
        {
          name = "public";
          namespace = "web";
          sectionName = "nijiiro";
        }
      ];
      hostnames = [ "nijiiro.maril.blue" ];
      rules = [
        {
          backendRefs = [
            {
              name = "nijiiro";
              port = 8080;
            }
          ];
        }
      ];
    };
  };

  kubernetes.resources.httproutes.nijiiro-redirect = {
    metadata.namespace = "nijiiro";
    spec = {
      parentRefs = [
        {
          name = "public";
          namespace = "web";
          sectionName = "http";
        }
      ];
      hostnames = [ "nijiiro.maril.blue" ];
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
