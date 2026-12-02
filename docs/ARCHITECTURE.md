# 架构与约定

这份蓝图的形状来自一套长期运行的 k3s + ArgoCD 部署仓，去掉全部集群特有取值后保留下来。
它解决的不是「怎么装一个 app」，而是「一台机器上几十个服务怎么可持续地管」。

## 1. 目录与事实源

```
all-services/<env>/      # 唯一环境目录，ArgoCD 同步的路径
charts/                  # 通用 chart（本仓只含 fd-service）
argocd/                  # Application / ApplicationSet 模板
```

原则：**清单即事实源**。集群里的对象由 ArgoCD 从 git 同步得到，人工 `kubectl apply`
只用于应急，且事后必须回灌 git，否则下次 selfHeal 会把它抹掉。

## 2. 一个通用 chart + 显式 values，而不是每服务一个 chart

`fd-service` 是「Deployment + Service（可选 PVC/Ingress/ConfigMap）」的通用模板。
它只有四个形态开关，**不为任何具体服务开分支**——一旦某个服务需要第五种形态，
说明它该有独立 chart，而不是往通用模板里塞 `if service == ...`。

`resources` 刻意**没有默认值**：模板缺它时直接 `fail`。原因是迁移时「统一默认」
会悄悄改掉某个服务的真实配额；逼 values 显式写出，迁移判据才能是「渲染结果逐字段等价」。

## 3. App-of-apps 与 ApplicationSet

- 少量、形态各异的长驻服务：一份 `Application` 指一个目录（或一个目录下的多个文件）。
- 大量、同构、按参数展开的单元（例如「每个数据源一个 CronJob」）：用 `ApplicationSet`
  + 一个渲染模板 chart，参数从每源的 manifest 注入。模板**不含机队绑定取值**，
  取值经 `helm.parameters` 传入。

## 4. 滚动策略：Recreate vs Rolling

- 无本地状态的服务：默认 Rolling。
- 持有单写本地库 / 单实例状态、且「旧进程残留会抢写」的服务：**Recreate**。
  代价是秒级中断，收益是每次换片都把旧进程整体销毁重建，不留孤儿。

## 5. ignoreDifferences：两处必须忽略，否则自愈会帮倒忙

1. **带凭据的 Secret**：若值在 git 里声明，轮换后 Argo 的 selfHeal 会把旧值写回去。
   只对「确实在 git 里写了值」的那一条 Secret 忽略相应字段；按名字引用 Secret 的服务不需要。
2. **`kubectl rollout restart` 的 `restartedAt` 注解**：它永远不在 git 里，不忽略会让
   Application 永久 `OutOfSync`，真正的漂移就淹没在噪音里。

## 6. NodePort 台账

若用 NodePort 暴露服务，维护一份**端口台账**：新增/改端口先改台账再改清单。
冻结端口单独列出。没有台账时，两个服务抢同一个 NodePort 是迟早的事，而且报错发生在部署时。

## 7. 公开蓝图 / 私有取值分离

本仓只放**可复用骨架**：chart、模板、占位示例、架构说明。
真实取值（集群地址、域名、Secret 名、节点绑定、端口台账）留在私有仓。
这样既开源了可复用的形状，又不把运行中集群的拓扑交出去。

## 8. 验证走「真落点」

服务端进程常常由 supervisor 托管，`kubectl logs` 可能看不到子进程输出。
判定「新代码是否在位 / 是否真的工作」时，用 in-pod `exec` 直接查产物或跑探针，
不要只看「提交在祖先链里」或「日志看起来没问题」。
