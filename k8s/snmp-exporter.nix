{ kubenix, ... }:
let
  snmpExporterChart = kubenix.lib.helm.fetch {
    repo = "https://prometheus-community.github.io/helm-charts";
    chart = "prometheus-snmp-exporter";
    version = "9.21.1";
    sha256 = "sha256-rjtZMrW4iEPct1QGCpiYhBZfOwR4/ZZG36n6h9r6qA4=";
  };
in
{
  imports = with kubenix.modules; [
    k8s
    helm
  ];

  kubenix.project = "my-cluster";
  kubernetes.version = "1.37";

  kubernetes.helm.releases.snmp-exporter = {
    chart = snmpExporterChart;
    namespace = "monitoring";
    values.config = ''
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
          - 1.3.6.1.4.1.119.2.3.84.2.6.2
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
          - name: picoHeapUtil
            oid: 1.3.6.1.4.1.119.2.3.84.2.6.2
            type: gauge
        procurve:
          walk:
          - 1.3.6.1.2.1.2.2.1.2
          - 1.3.6.1.2.1.2.2.1.8
          - 1.3.6.1.2.1.31.1.1.1.6
          - 1.3.6.1.2.1.31.1.1.1.10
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
          - name: hpLocalMemAllocBytes
            oid: 1.3.6.1.4.1.11.2.14.11.5.1.1.2.1.1.1.7
            type: gauge
            indexes:
            - labelname: hpLocalMemSlotIndex
              type: gauge
          - name: ifHCInOctets
            oid: 1.3.6.1.2.1.31.1.1.1.6
            type: counter
            indexes:
            - labelname: ifIndex
              type: gauge
            lookups:
            - labels:
              - ifIndex
              labelname: ifDescr
              oid: 1.3.6.1.2.1.2.2.1.2
              type: DisplayString
          - name: ifHCOutOctets
            oid: 1.3.6.1.2.1.31.1.1.1.10
            type: counter
            indexes:
            - labelname: ifIndex
              type: gauge
            lookups:
            - labels:
              - ifIndex
              labelname: ifDescr
              oid: 1.3.6.1.2.1.2.2.1.2
              type: DisplayString
    '';
  };
}
