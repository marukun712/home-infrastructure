# home-infrastructure

自宅クラウド用kubenix config

## 準備

```bash
export NODE_IP=hoge
```

## 初回構築

```bash
# maintenance modeで
talosctl get disks --insecure --nodes $NODE_IP

# secretの生成
talosctl gen secrets -o secrets.yaml

talosctl gen config my-cluster https://$NODE_IP:6443 --with-secrets secrets.yaml --install-disk /dev/sda --config-patch-control-plane @patch.yaml --config-patch @wg-patch.yaml

talosctl apply-config --insecure --nodes $NODE_IP --file controlplane.yaml
rm controlplane.yaml worker.yaml
export TALOSCONFIG="./talosconfig"

talosctl config endpoints $NODE_IP
talosctl config nodes $NODE_IP
talosctl bootstrap # 初回のみ

talosctl kubeconfig ./kubeconfig

export KUBECONFIG=./kubeconfig
kubectl get nodes
```

## Kubernetes リソースの適用

ビルド

```bash
./build.sh
```

シークレットを作っていない場合は作る

```bash
kubectl -n monitoring create secret generic grafana-admin --from-literal=admin-user=admin --from-literal=admin-password=
kubectl -n immich create secret generic immich-db --from-literal=password=
kubectl -n netbird create secret generic netbird-mgmt-api-key --from-literal=NB_API_KEY=$(cat netbird-pat)
kubectl -n nijiiro create secret generic nijiiro --from-literal=REPO_SIGNING_KEY= --from-literal=ADMIN_PASSWORD=
```

RustPBXの管理パスワード設定

```bash
kubectl -n rustpbx exec deploy/rustpbx -- /app/rustpbx --conf /etc/rustpbx/config.toml --super-username admin --super-password <password>
```

```bash
kubectl apply --server-side -f out/<service>
```

## Talos 設定の変更 (2回目以降)

```bash
talosctl gen config my-cluster https://$NODE_IP:6443 --with-secrets secrets.yaml --install-disk /dev/sda --config-patch-control-plane @patch.yaml --config-patch @wg-patch.yaml
talosctl config endpoints $NODE_IP
talosctl config nodes $NODE_IP
talosctl apply-config --nodes $NODE_IP --file controlplane.yaml
```

## 各種configの取得

talosconfig:

```bash
talosctl gen config my-cluster https://$NODE_IP:6443 --with-secrets secrets.yaml --output-types talosconfig -o talosconfig --force
```

kubeconfig:

```bash
talosctl kubeconfig ./kubeconfig
```

## NetBirdのデプロイ

netbird/inventory.iniでNetBirdをインストールするサーバーのIPを指定

```ini
[netbird]
160.236.116.20 ansible_user=mni-user
```

インストールする

```bash
cd netbird
sh update.sh
```

## NetBird Operator のデプロイ

PATをnetbird-patに保存して実行

```bash
sh tf.sh plan
sh tf.sh apply
```

## Relay VMのデプロイ

公開Podのインターネット入口

wg-relay/inventory.iniにVMのipを入れる

```ini
[wg_relay]
160.236.116.21 ansible_user=mni-user
```

転送するポートはwg-relay/templates/nftables.conf.j2で設定。

クラスタ用の鍵生成

```bash
wg genkey | tee wg-privatekey | wg pubkey
```
pkをwg-relay/group_vars/all.ymlのwg_cluster_public_keyに書く

```bash
cd wg-relay
sh update.sh
```

Talos終端側

```bash
cp wg-patch.example.yaml wg-patch.yaml
```

- `privateKey`: wg-privatekeyの中身
- `peers[0].publicKey`: update.shの最後に表示されるserver_pk
- `peers[0].endpoint`: VMのIPとポート

### 公開するサービスを増やす

GatewayでTLS終端をする場合は追加

```nix
{
  name = "<name>";
  protocol = "HTTPS";
  port = 443;
  hostname = "example.maril.blue";
  tls = {
    mode = "Terminate";
    certificateRefs = [ { name = "<name>-tls"; } ];
  };
  allowedRoutes.namespaces.from = "All";
}
```

Gateway -> サービスのHTTPRouteをサービスごとのnixファイルに追加する

```nix
kubernetes.customTypes = [
  { group = "gateway.networking.k8s.io"; version = "v1"; kind = "HTTPRoute"; attrName = "httproutes"; }
];

kubernetes.resources.httproutes.<name> = {
  metadata.namespace = "<namespace>";
  spec = {
    parentRefs = [ { name = "public"; namespace = "web"; sectionName = "<name>"; } ];
    hostnames = [ "example.maril.blue" ];
    rules = [ { backendRefs = [ { name = "<service>"; port = <port>; } ]; } ];
  };
};
```

## アクセスできるサービス

| サービス         | URL                                                    | Service           | Namespace   |
| ---------------- | ------------------------------------------------------ | ----------------- | ----------- |
| Grafana          | http://grafana.monitoring.syakechan.internal           | grafana           | monitoring  |
| Prometheus       | http://prometheus-server.monitoring.syakechan.internal | prometheus-server | monitoring  |
| Immich           | http://immich-server.immich.syakechan.internal:2283    | immich-server     | immich      |
| Kubernetes API   | https://kubernetes.default.syakechan.internal          | kubernetes        | default     |
| NetBird 管理画面 | https://netbird.maril.blue                             | -                 | -           |
| Uptime Kuma      | https://status.maril.blue                              | uptime-kuma       | uptime-kuma |
| Uptime Kuma (LL) | https://ll-status.maril.blue                           | ll-uptime-kuma    | uptime-kuma |
| RustPBX          | http://rustpbx.rustpbx.syakechan.internal/console/     | rustpbx           | rustpbx     |
| nijiiro          | https://nijiiro.maril.blue                             | nijiiro           | nijiiro     |

NetBird公開を増やすときはそのサービスのファイルにNetworkResourceを追加する

```nix
kubernetes.customTypes = [
  { group = "netbird.io"; version = "v1alpha1"; kind = "NetworkResource"; attrName = "networkresources"; }
];

kubernetes.resources.networkresources.<name> = {
  metadata.namespace = "<namespace>";
  spec = {
    networkRouterRef = { name = "cluster"; namespace = "netbird"; };
    serviceRef.name = "<service>";
    groups = [ { name = "kubernetes-services"; } ];
  };
};
```

### kubectlの設定

kubeconfigの宛先をLAN IPではなくNetBird IPにする

```bash
kubectl config set-cluster my-cluster --server=https://kubernetes.default.syakechan.internal
kubectl config set-cluster my-cluster --tls-server-name=kubernetes.default.svc
```

## deadman

```bash
sh deadman.sh
```
