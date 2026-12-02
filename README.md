# fd-infra-blueprint

一套 k3s + ArgoCD GitOps 部署仓的**脱敏开源蓝图**。

它来自一个长期运行的内部部署仓，去掉了全部集群特有取值（真实 IP、内网主机名、
域名、Secret 名、端口台账、运维脚本），只保留可复用的形状：

- `charts/fd-service/` — 通用服务模板：Deployment + Service，可选 PVC / Ingress / ConfigMap，
  一个服务可以有多个进程。刻意不带「每服务分支」，也不给 resources 默认值。
- `examples/values/` — 可渲染的完整 values 示例（web + api 双进程、PVC、Ingress）。
- `examples/argocd/` — 通用 ArgoCD Application 模板，含两条实战必需的 `ignoreDifferences`。
- `docs/ARCHITECTURE.md` — 这套形状背后的约定：事实源、通用 chart、App-of-apps/ApplicationSet、
  Recreate vs Rolling、NodePort 台账、公开/私有分离、验证走真落点。

## 这不是什么

- 不是可直接部署的清单：没有真实取值，示例域名/镜像都是占位。
- 不是那个内部部署仓的镜像：真实取值、集群拓扑、运维脚本**永远留在私有侧**。

## 快速试

```bash
helm template demo ./charts/fd-service -f examples/values/web-api.yaml
```

渲染结果就是个普通 Deployment + Service（+ PVC + Ingress），可直接对照自己的业务改成 values。

## 许可

MIT，见 `LICENSE`。
