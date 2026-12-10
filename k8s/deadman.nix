{
  kubenix,
  pkgs,
  ...
}:
let
  # deadman: https://github.com/upa/deadman
  deadmanScript = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/upa/deadman/4746fd6aae3625b44e19cb3cac566e0544c04dc9/deadman";
    hash = "sha256-fBAGfw4OpDRu3yDKXCbCpalRxdLKECodA8CILLdoHAM=";
  };
in
{
  imports = with kubenix.modules; [
    k8s
  ];

  kubenix.project = "my-cluster";
  kubernetes.version = "1.37";

  kubernetes.resources.configMaps.deadman = {
    metadata.namespace = "monitoring";
    data = {
      "deadman" = builtins.readFile deadmanScript;
      "deadman.conf" = ''
        SW01	192.168.99.1
        RT01	192.168.99.11
        RT02	192.168.99.12
      '';
    };
  };

  kubernetes.resources.deployments.deadman = {
    metadata.namespace = "monitoring";
    spec = {
      replicas = 1;
      selector.matchLabels.app = "deadman";
      template = {
        metadata.labels.app = "deadman";
        spec = {
          hostNetwork = true;
          dnsPolicy = "ClusterFirstWithHostNet";
          containers.deadman = {
            image = "nicolaka/netshoot:v0.17";
            command = [
              "sleep"
              "infinity"
            ];
            env = [
              {
                name = "TERM";
                value = "xterm-256color";
              }
            ];
            volumeMounts = [
              {
                name = "config";
                mountPath = "/etc/deadman";
              }
            ];
          };
          volumes = [
            {
              name = "config";
              configMap.name = "deadman";
            }
          ];
        };
      };
    };
  };
}
