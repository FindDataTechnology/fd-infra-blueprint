{{/*
fd-service 的公共模板。

设计原则：**没有分支**。除了 pvc/ingress/configmap 三个形态开关，模板里不应出现
「为某个服务开的分支」——那种情况该给该服务一个独立 chart（见
openspec/changes/introduce-fd-service-chart 的 design D4）。
*/}}

{{/* 服务名：values.name 必填 */}}
{{- define "fd-service.name" -}}
{{- required "values.name 必填（服务名，如 my-service）" .Values.name -}}
{{- end -}}

{{/* 进程名：<name> 若只有一项且同名，否则 <name>-<process> */}}
{{- define "fd-service.procName" -}}
{{- $root := .root -}}
{{- $p := .proc -}}
{{- if eq $p.name $root.Values.name -}}
{{- $p.name -}}
{{- else -}}
{{- printf "%s-%s" $root.Values.name $p.name -}}
{{- end -}}
{{- end -}}

{{/* 统一 label */}}
{{- define "fd-service.labels" -}}
app.kubernetes.io/name: {{ include "fd-service.name" . }}
app.kubernetes.io/managed-by: Helm
{{- end -}}

{{/* 每个进程必须显式给 resources —— 不给默认值，避免迁移时悄悄改配额 */}}
{{- define "fd-service.requireResources" -}}
{{- $p := . -}}
{{- if not $p.resources -}}
{{- fail (printf "process %q 缺 resources —— 本 chart 不提供默认配额（默认值会在迁移时悄悄改掉线上实际用量）" $p.name) -}}
{{- end -}}
{{- end -}}
