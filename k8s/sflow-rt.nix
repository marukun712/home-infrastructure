{ kubenix, ... }:
{
  imports = with kubenix.modules; [
    k8s
  ];

  kubenix.project = "my-cluster";
  kubernetes.version = "1.37";

  kubernetes.resources.deployments.sflow-rt = {
    metadata.namespace = "monitoring";
    spec = {
      replicas = 1;
      selector.matchLabels.app = "sflow-rt";
      template = {
        metadata.labels.app = "sflow-rt";
        spec = {
          containers.sflow-rt = {
            image = "sflow/prometheus:latest";
            ports = [
              {
                name = "http";
                containerPort = 8008;
              }
              {
                name = "sflow";
                containerPort = 6343;
                protocol = "UDP";
              }
            ];
          };
        };
      };
    };
  };

  kubernetes.resources.services.sflow-rt = {
    metadata.namespace = "monitoring";
    spec = {
      type = "NodePort";
      externalTrafficPolicy = "Local";
      selector.app = "sflow-rt";
      ports = [
        {
          name = "http";
          port = 8008;
          targetPort = 8008;
        }
        {
          name = "sflow";
          port = 6343;
          targetPort = 6343;
          nodePort = 30643;
          protocol = "UDP";
        }
      ];
    };
  };
}
