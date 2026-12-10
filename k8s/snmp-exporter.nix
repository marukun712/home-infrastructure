{ kubenix, ... }:
{
  imports = with kubenix.modules; [
    k8s
  ];

  kubenix.project = "my-cluster";
  kubernetes.version = "1.37";

  # snmp.yml format: https://github.com/prometheus/snmp_exporter/blob/main/snmp.yml
  # IX private MIB: https://jpn.nec.com/univerge/ix/Manual/MIB/PICO-SMI-MIB.txt
  # ProCurve MIB: https://mibs.observium.org/object/NETSWITCH-MIB/hpLocalMemTotalBytes
  kubernetes.resources.configMaps.snmp-exporter = {
    metadata.namespace = "monitoring";
    data."snmp.yml" = ''
      auths:
        syakechan_v2:
          community: syakechan
          version: 2
      modules:
        ix:
          walk:
          - 1.3.6.1.2.1.2.2.1.2
          - 1.3.6.1.2.1.2.2.1.8
          - 1.3.6.1.4.1.119.2.3.84.2.1.1
          - 1.3.6.1.4.1.119.2.3.84.2.5.3
          - 1.3.6.1.4.1.119.2.3.84.2.6.1
          - 1.3.6.1.4.1.119.2.3.84.2.6.2
          - 1.3.6.1.4.1.119.2.3.84.15.1.1
          metrics:
          - name: ifOperStatus
            oid: 1.3.6.1.2.1.2.2.1.8
            type: gauge
            indexes:
            - labelname: ifIndex
              type: gauge
            lookups:
            - labels:
              - ifIndex
              labelname: ifDescr
              oid: 1.3.6.1.2.1.2.2.1.2
              type: DisplayString
          - name: picoCelsius
            oid: 1.3.6.1.4.1.119.2.3.84.2.1.1
            type: gauge
          - name: picoSchedRtUtl1Min
            oid: 1.3.6.1.4.1.119.2.3.84.2.5.3
            type: gauge
          - name: picoHeapSize
            oid: 1.3.6.1.4.1.119.2.3.84.2.6.1
            type: gauge
          - name: picoHeapUtil
            oid: 1.3.6.1.4.1.119.2.3.84.2.6.2
            type: gauge
          - name: naptCacheEntries
            oid: 1.3.6.1.4.1.119.2.3.84.15.1.1.1.2
            type: gauge
            indexes:
            - labelname: naptCacheIfIndex
              type: gauge
          - name: naptCachePeak
            oid: 1.3.6.1.4.1.119.2.3.84.15.1.1.1.3
            type: gauge
            indexes:
            - labelname: naptCacheIfIndex
              type: gauge
          - name: naptCacheOverflows
            oid: 1.3.6.1.4.1.119.2.3.84.15.1.1.1.5
            type: counter
            indexes:
            - labelname: naptCacheIfIndex
              type: gauge
        procurve:
          walk:
          - 1.3.6.1.2.1.2.2.1.2
          - 1.3.6.1.2.1.2.2.1.8
          - 1.3.6.1.4.1.11.2.14.11.1.2.6.1
          - 1.3.6.1.4.1.11.2.14.11.5.1.1.2.1.1
          - 1.3.6.1.4.1.11.2.14.11.5.1.9.6.1
          metrics:
          - name: ifOperStatus
            oid: 1.3.6.1.2.1.2.2.1.8
            type: gauge
            indexes:
            - labelname: ifIndex
              type: gauge
            lookups:
            - labels:
              - ifIndex
              labelname: ifDescr
              oid: 1.3.6.1.2.1.2.2.1.2
              type: DisplayString
          - name: hpSwitchCpuStat
            oid: 1.3.6.1.4.1.11.2.14.11.5.1.9.6.1
            type: gauge
          - name: hpLocalMemTotalBytes
            oid: 1.3.6.1.4.1.11.2.14.11.5.1.1.2.1.1.1.5
            type: gauge
            indexes:
            - labelname: hpLocalMemSlotIndex
              type: gauge
          - name: hpLocalMemFreeBytes
            oid: 1.3.6.1.4.1.11.2.14.11.5.1.1.2.1.1.1.6
            type: gauge
            indexes:
            - labelname: hpLocalMemSlotIndex
              type: gauge
          - name: hpLocalMemAllocBytes
            oid: 1.3.6.1.4.1.11.2.14.11.5.1.1.2.1.1.1.7
            type: gauge
            indexes:
            - labelname: hpLocalMemSlotIndex
              type: gauge
          - name: hpicfSensorStatus
            oid: 1.3.6.1.4.1.11.2.14.11.1.2.6.1.4
            type: gauge
            indexes:
            - labelname: hpicfSensorIndex
              type: gauge
            lookups:
            - labels:
              - hpicfSensorIndex
              labelname: hpicfSensorDescr
              oid: 1.3.6.1.4.1.11.2.14.11.1.2.6.1.7
              type: DisplayString
    '';
  };

  kubernetes.resources.deployments.snmp-exporter = {
    metadata.namespace = "monitoring";
    spec = {
      replicas = 1;
      selector.matchLabels.app = "snmp-exporter";
      template = {
        metadata.labels.app = "snmp-exporter";
        spec = {
          containers.snmp-exporter = {
            image = "prom/snmp-exporter:v0.31.0";
            args = [ "--config.file=/etc/snmp_exporter/snmp.yml" ];
            ports = [
              {
                name = "http";
                containerPort = 9116;
              }
            ];
            volumeMounts = [
              {
                name = "config";
                mountPath = "/etc/snmp_exporter";
              }
            ];
          };
          volumes = [
            {
              name = "config";
              configMap.name = "snmp-exporter";
            }
          ];
        };
      };
    };
  };

  kubernetes.resources.services.snmp-exporter = {
    metadata.namespace = "monitoring";
    spec = {
      selector.app = "snmp-exporter";
      ports = [
        {
          name = "http";
          port = 9116;
          targetPort = 9116;
        }
      ];
    };
  };
}
