{{/*
StatefulSet of a manager node type.
Usage: include "wazuh.manager.statefulset" (dict "root" . "type" "master")
*/}}
{{- define "wazuh.manager.statefulset" -}}
{{- $root := .root -}}
{{- $type := .type -}}
{{- $values := $root.Values -}}
{{- $node := index $values.wazuh $type -}}
{{- $webhook := $values.webhookListener -}}
{{- $fullname := include "wazuh.fullname" $root -}}
{{- $image := printf "%s:%v" $values.wazuh.images.repository $values.wazuh.images.tag -}}
{{- /* "status" lists authd as stopped when the configuration disables it. */ -}}
{{- $status := printf "/var/wazuh-manager/bin/wazuh-manager-control status 2>/dev/null%s" (eq (toString $values.wazuh.config.auth.disabled) "true" | ternary " | grep -v authd" "") -}}
{{- $check := dict "exec" (dict "command" (list "/bin/sh" "-c" (printf "! %s | grep -qE 'not running|failed to start|refused its configuration'" $status))) -}}
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: {{ $fullname }}-manager-{{ $type }}
  namespace: {{ $root.Release.Namespace }}
  labels:
    app: {{ $fullname }}-manager
    node-type: {{ $type }}
  annotations:
    {{- toYaml $node.annotations | nindent 4 }}
spec:
  {{- with $node.extraSpec.statefulSet }}
  {{- toYaml . | nindent 2 }}
  {{- end }}
  replicas: {{ eq $type "master" | ternary 1 $node.replicas }}
  selector:
    matchLabels:
      app: {{ $fullname }}-manager
      node-type: {{ $type }}
  serviceName: {{ $fullname }}-manager-cluster
  podManagementPolicy: Parallel
  template:
    metadata:
      labels:
        app: {{ $fullname }}-manager
        node-type: {{ $type }}
        {{- with $node.extraPodLabels }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
      annotations:
        kubectl.kubernetes.io/default-container: wazuh-manager
        {{- if $values.autoreload.enabled }}
        checksum/configmap: {{ include (print $root.Template.BasePath "/manager/configmap.yaml") $root | sha256sum }}
        checksum/remoted-certificate: {{ include (print $root.Template.BasePath "/certs/remoted/certificate.yaml") $root | sha256sum }}
        checksum/apid-certificate: {{ include (print $root.Template.BasePath "/certs/apid/certificate.yaml") $root | sha256sum }}
        checksum/credentials: {{ toYaml (list $values.credentials $values.wazuh.authd) | sha256sum }}
        {{- end }}
        {{- if and $webhook.enabled (eq $type "master") }}
        {{- with $webhook.podAnnotations }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
        {{- end }}
        {{- with $node.annotations }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
    spec:
      serviceAccountName: {{ include "wazuh.manager.serviceAccountName" $root }}
      {{- with $node.extraSpec.pod }}
      {{- toYaml . | nindent 6 }}
      {{- end }}
      automountServiceAccountToken: {{ $values.wazuh.serviceAccount.automountServiceAccountToken | default false }}
      # The variables of the Services, such as WAZUH_PORT, would mix with the settings of the image.
      enableServiceLinks: false
      {{- with $values.wazuh.nodeSelector }}
      nodeSelector:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with $node.tolerations }}
      tolerations:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- if or $node.podAntiAffinity $node.affinity }}
      affinity:
        {{- with $node.affinity }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
        {{- if eq (toString $node.podAntiAffinity) "hard" }}
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            - topologyKey: {{ $node.podAntiAffinityTopologyKey }}
              labelSelector:
                matchLabels:
                  app: {{ $fullname }}-manager
                  node-type: {{ $type }}
        {{- else if eq (toString $node.podAntiAffinity) "soft" }}
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
            - weight: 100
              podAffinityTerm:
                topologyKey: {{ $node.podAntiAffinityTopologyKey }}
                labelSelector:
                  matchLabels:
                    app: {{ $fullname }}-manager
                    node-type: {{ $type }}
        {{- end }}
      {{- end }}
      {{- with $node.dnsPolicy }}
      dnsPolicy: {{ . }}
      {{- end }}
      {{- with $node.dnsConfig }}
      dnsConfig:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- if $values.wazuh.images.imagePullSecrets.enabled }}
      imagePullSecrets:
        {{- range $values.wazuh.images.imagePullSecrets.secret }}
        - name: {{ . }}
        {{- end }}
      {{- end }}
      volumes:
        - name: config
          configMap:
            name: {{ $fullname }}-manager-config
        - name: authd-pass
          secret:
            secretName: {{ include "wazuh.authd.secretName" $root }}
        - name: tls
          projected:
            defaultMode: 0400
            sources:
              - secret:
                  name: remoted-tls
                  items:
                    - key: ca.crt
                      path: root-ca.pem
                    - key: tls.crt
                      path: remoted.pem
                    - key: tls.key
                      path: remoted-key.pem
              - secret:
                  name: apid-tls
                  items:
                    - key: tls.crt
                      path: apid.pem
                    - key: tls.key
                      path: apid-key.pem
              - secret:
                  name: {{ include "wazuh.indexer.caSecretName" $root }}
                  items:
                    - key: ca.crt
                      path: indexer-ca.pem
        - name: certs
          emptyDir:
            medium: Memory
        {{- if $webhook.enabled }}
        - name: wazuh-webhook-tls
          secret:
            secretName: {{ $webhook.tls.existingSecret | default (printf "%s-webhook-listener-tls" $fullname) }}
        - name: wazuh-webhook-script
          configMap:
            name: {{ $fullname }}-webhook-script
        {{- end }}
        {{- with $node.additionalVolumes }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
      initContainers:
        - name: install-config
          image: {{ $image | quote }}
          imagePullPolicy: {{ $values.wazuh.images.pullPolicy }}
          command:
            - /bin/bash
            - -ec
            - |
              # Copied next to its place, then renamed: a directory that exists is complete.
              seed() {
                [ -d "/data$1" ] && return
                rm -rf "/data$1.tmp"
                mkdir -p "/data$(dirname "$1")"
                cp -a "$1" "/data$1.tmp"
                mv "/data$1.tmp" "/data$1"
              }
              seed /etc/wazuh-manager
              seed /var/wazuh-manager/data

              # Replaced at every start: these files belong to the image and to this chart.
              etc=/data/etc/wazuh-manager
              install -g 101 -m 0640 /etc/wazuh-manager/wazuh-manager.schema.json "$etc/"
              install -g 101 -m 0660 /config/{{ $type }}.conf "$etc/wazuh-manager.conf"
              install -g 101 -m 0640 /authd/authd.pass "$etc/"
              {{- if eq $type "master" }}
              {{- range $values.wazuh.agentGroupConf }}
              install -d -o 101 -g 101 -m 0770 "$etc/shared/{{ .name }}"
              install -o 101 -g 101 -m 0660 "/config/{{ .name }}-agent.conf" "$etc/shared/{{ .name }}/agent.conf"
              {{- end }}
              {{- end }}

              # The manager refuses certificates that are links or that its own user can write.
              install -g 101 -m 0640 /tls/*.pem /certs/
          {{- with $node.resources }}
          resources:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          volumeMounts:
            - name: data
              mountPath: /data
              subPath: wazuh
            - name: config
              mountPath: /config
              readOnly: true
            - name: authd-pass
              mountPath: /authd
              readOnly: true
            - name: tls
              mountPath: /tls
              readOnly: true
            - name: certs
              mountPath: /certs
        {{- with $values.wazuh.extraInitContainers }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
      containers:
        - name: wazuh-manager
          {{- with $node.extraSpec.container }}
          {{- toYaml . | nindent 10 }}
          {{- end }}
          image: {{ $image | quote }}
          imagePullPolicy: {{ $values.wazuh.images.pullPolicy }}
          {{- with $node.resources }}
          resources:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          {{- include "wazuh.probes" (dict "values" $node "check" $check) | nindent 10 }}
          {{- with $node.securityContext }}
          securityContext:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          env:
            - name: WAZUH_NODE_TYPE
              value: {{ $type }}
            {{- if $values.global.dualStack.enabled }}
            # The entrypoint writes this address into the agent listeners, 0.0.0.0 without it.
            - name: WAZUH_REMOTE_BIND_ADDR
              value: "::"
            {{- end }}
            {{- $keys := list "WAZUH_CLUSTER_KEY" "WAZUH_INDEXER_MANAGER_PASSWORD" }}
            {{- if eq $type "master" }}
            {{- $keys = concat $keys (list "WAZUH_MANAGER_API_PASSWORD" "WAZUH_MANAGER_WUI_PASSWORD") }}
            {{- end }}
            {{- include "wazuh.credentials.env" (dict "root" $root "keys" $keys) | nindent 12 }}
            {{- with $node.additionalEnv }}
            {{- toYaml . | nindent 12 }}
            {{- end }}
          ports:
            {{- range include "wazuh.manager.agentPorts" $root | fromYamlArray }}
            - containerPort: {{ .port }}
              name: {{ .name }}
            {{- end }}
            - containerPort: {{ $values.wazuh.service.port }}
              name: cluster
            {{- if eq $type "master" }}
            {{- range $node.service.ports }}
            - containerPort: {{ .targetPort }}
              name: {{ .name }}
              protocol: {{ .protocol | default "TCP" }}
            {{- end }}
            {{- end }}
          volumeMounts:
            # PVC
            - name: data
              mountPath: /etc/wazuh-manager
              subPath: wazuh/etc/wazuh-manager
            {{- range list "api/configuration" "data" "logs" "queue" "var/multigroups" }}
            - name: data
              mountPath: /var/wazuh-manager/{{ . }}
              subPath: wazuh/var/wazuh-manager/{{ . }}
            {{- end }}
            # Certs
            - name: certs
              mountPath: /etc/wazuh-manager/ca/root-ca.pem
              subPath: root-ca.pem
            {{- range list "root-ca" "indexer-ca" "remoted" "remoted-key" "apid" "apid-key" }}
            - name: certs
              mountPath: /etc/wazuh-manager/certs/{{ . }}.pem
              subPath: {{ . }}.pem
            {{- end }}
            {{- with $node.additionalVolumeMounts }}
            {{- toYaml . | nindent 12 }}
            {{- end }}
        {{- if $webhook.enabled }}
        - name: wazuh-webhook-listener
          image: {{ $image | quote }}
          imagePullPolicy: {{ $values.wazuh.images.pullPolicy }}
          command:
            - /var/wazuh-manager/framework/python/bin/python3
            - /scripts/kubernetes-webhook.py
          securityContext:
            runAsUser: 101
            runAsGroup: 101
            allowPrivilegeEscalation: false
            capabilities:
              drop: ["ALL"]
          env:
            - name: PYTHONUNBUFFERED
              value: "1"
            - name: WEBHOOK_PORT
              value: {{ $webhook.service.containerPort | quote }}
            - name: WEBHOOK_CERT
              value: /certs/tls.crt
            - name: WEBHOOK_CERT_KEY
              value: /certs/tls.key
            {{- with $webhook.extraEnvVars }}
            {{- toYaml . | nindent 12 }}
            {{- end }}
          ports:
            - name: https
              containerPort: {{ $webhook.service.containerPort }}
          {{- with $webhook.resources }}
          resources:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          {{- with $webhook.livenessProbe }}
          livenessProbe:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          {{- with $webhook.readinessProbe }}
          readinessProbe:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          volumeMounts:
            - name: wazuh-webhook-tls
              mountPath: /certs
              readOnly: true
            - name: wazuh-webhook-script
              mountPath: /scripts
              readOnly: true
            # The whole queue, not queue/sockets: the entrypoint of the manager only fills an empty queue,
            # and the kubelet creates the directory that a subPath names.
            - name: data
              mountPath: /var/wazuh-manager/queue
              subPath: wazuh/var/wazuh-manager/queue
              readOnly: true
        {{- end }}
  volumeClaimTemplates:
    - apiVersion: v1
      kind: PersistentVolumeClaim
      metadata:
        name: data
        {{- with $node.pvc.extraLabels }}
        labels:
          {{- toYaml . | nindent 10 }}
        {{- end }}
      spec:
        accessModes:
          - ReadWriteOnce
        resources:
          requests:
            storage: {{ $node.storageSize }}
        {{- with $node.storageClass }}
        storageClassName: {{ eq "-" . | ternary "" . | quote }}
        {{- end }}
{{- end -}}
