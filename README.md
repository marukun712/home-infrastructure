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

転送するポートはwg-relay/group_vars/all.ymlのwg_forwardsで指定する。クラスタ側のEnvoyはNodePort (80 -> 30080, 443 -> 30443) で受ける

```yaml
wg_forwards:
  - protocol: tcp
    port: 80
    target_port: 30080
```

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

k8s/envoy-gateway.nixにルートを追記

```nix
kubernetes.resources.httproutes.<name> = {
  metadata.namespace = "web";
  spec = {
    parentRefs = [ { name = "public"; sectionName = "http"; } ];
    hostnames = [ "example.maril.blue" ];
    rules = [ { backendRefs = [ { name = "<service>"; port = 80; } ]; } ];
  };
};
```

## アクセスできるサービス

| サービス         | URL                                                    | Service           | Namespace  |
| ---------------- | ------------------------------------------------------ | ----------------- | ---------- |
| Grafana          | http://grafana.monitoring.syakechan.internal           | grafana           | monitoring |
| Prometheus       | http://prometheus-server.monitoring.syakechan.internal | prometheus-server | monitoring |
| Immich           | http://immich-server.immich.syakechan.internal:2283    | immich-server     | immich     |
| Kubernetes API   | https://kubernetes.default.syakechan.internal          | kubernetes        | default    |
| NetBird 管理画面 | https://netbird.maril.blue                             | -                 | -          |

公開するサービスを増やすときはk8s/netbird.nixにNetworkResourceを追加する

### kubectlの設定

kubeconfigの宛先をLAN IPではなくNetBird IPにする

```bash
kubectl config set-cluster my-cluster --server=https://kubernetes.default.syakechan.internal
kubectl config set-cluster my-cluster --tls-server-name=kubernetes.default.svc
```
