{{/* vim: set filetype=mustache: */}}
{{/*
Expand the name of the chart.
*/}}
{{- define "wazuh.name" -}}
{{- default "wazuh" .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
*/}}
{{- define "wazuh.fullname" -}}
  {{- if .Values.fullnameOverride -}}
    {{ .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
  {{- else -}}
    {{- $name := default "wazuh" .Values.nameOverride -}}
    {{- if contains $name .Release.Name -}}
      {{- .Release.Name | trunc 63 | trimSuffix "-" -}}
    {{- else -}}
      {{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{- define "wazuh.indexer.fullname" -}}
  {{- if .Values.indexer.fullnameOverride -}}
    {{ .Values.indexer.fullnameOverride | trunc 63 | trimSuffix "-" }}
  {{- else -}}
    {{ include "wazuh.fullname" . }}
  {{- end -}}
{{- end -}}

{{/*
URL the managers and the dashboard use to reach the indexer.
*/}}
{{- define "wazuh.indexer.url" -}}
{{- if .Values.indexer.enabled -}}
https://{{ include "wazuh.indexer.fullname" . }}-indexer:{{ .Values.indexer.service.httpPort }}
{{- else -}}
{{ .Values.externalIndexer.host }}:{{ .Values.externalIndexer.port }}
{{- end -}}
{{- end -}}

{{/*
Secret whose ca.crt signs the indexer certificate.
*/}}
{{- define "wazuh.indexer.caSecretName" -}}
{{- .Values.indexer.enabled | ternary "node-tls" .Values.externalIndexer.caSecret -}}
{{- end -}}

{{- define "wazuh.credentials.secretName" -}}
{{- .Values.credentials.existingSecret | default (printf "%s-credentials" (include "wazuh.fullname" .)) -}}
{{- end -}}

{{- define "wazuh.authd.secretName" -}}
{{- .Values.wazuh.authd.existingSecret | default "wazuh-authd-pass" -}}
{{- end -}}

{{/*
Environment entries read from the credentials Secret, whose keys are the variables the images expect.
Usage: include "wazuh.credentials.env" (dict "root" . "keys" (list "WAZUH_CLUSTER_KEY")) | nindent 12
*/}}
{{- define "wazuh.credentials.env" -}}
{{- $secret := include "wazuh.credentials.secretName" .root -}}
{{- $env := list -}}
{{- range .keys -}}
{{- $env = append $env (dict "name" . "valueFrom" (dict "secretKeyRef" (dict "name" $secret "key" .))) -}}
{{- end -}}
{{- toYaml $env -}}
{{- end -}}

{{/*
A password that meets the rules of Wazuh: 12 to 64 characters with a lowercase and an uppercase letter,
a digit and a symbol.
*/}}
{{- define "wazuh.randomPassword" -}}
{{- printf "%s.%s%s%s" (randAlphaNum 24) (randAlpha 2 | lower) (randAlpha 2 | upper) (randNumeric 3) -}}
{{- end -}}

{{/*
Encoded value for a key of a Secret the chart manages: the configured value, else the one already in the
cluster, else the generated one. "helm template" cannot read the cluster, so there it is always a new one.
Usage: include "wazuh.secretValue" (dict "stored" $data "key" "KEY" "configured" .Values.x "generated" "y")
*/}}
{{- define "wazuh.secretValue" -}}
{{- if .configured -}}
{{ .configured | toString | b64enc }}
{{- else -}}
{{ get .stored .key | default (b64enc .generated) }}
{{- end -}}
{{- end -}}

{{/*
Probes of a container: the ones in the values, with the check of the chart unless they bring another one.
Usage: include "wazuh.probes" (dict "values" .Values.indexer "check" (dict "httpGet" (dict "path" "/"))) | nindent 10
*/}}
{{- define "wazuh.probes" -}}
{{- $probes := dict -}}
{{- $check := .check -}}
{{- $values := .values -}}
{{- range $name := list "startupProbe" "livenessProbe" "readinessProbe" -}}
{{- with get $values $name -}}
{{- $handler := or .exec .httpGet .tcpSocket .grpc -}}
{{- $_ := set $probes $name (merge (deepCopy .) (empty $handler | ternary $check (dict))) -}}
{{- end -}}
{{- end -}}
{{- with $probes -}}
{{- toYaml . -}}
{{- end -}}
{{- end -}}

{{/*
Ports the agents connect to, on every manager. 1514 and 1515 only serve 4.x agents.
*/}}
{{- define "wazuh.manager.agentPorts" -}}
{{- $config := .Values.wazuh.config -}}
- name: agents-https
  port: {{ $config.remote.https.port }}
{{- if $config.remote.legacy.enabled }}
- name: agents-events
  port: {{ $config.remote.legacy.port }}
- name: registration
  port: {{ $config.auth.port }}
{{- end }}
{{- end -}}

{{/*
DNS names of a Service, as a YAML list.
Usage: include "wazuh.service.dnsNames" (dict "root" . "name" "wazuh") | fromYamlArray
*/}}
{{- define "wazuh.service.dnsNames" -}}
{{- $namespace := .root.Release.Namespace -}}
- {{ .name }}
- {{ .name }}.{{ $namespace }}
- {{ .name }}.{{ $namespace }}.svc
- {{ .name }}.{{ $namespace }}.svc.cluster.local
{{- end -}}

{{/*
Issuer of every leaf certificate. The components verify each other against a single CA.
*/}}
{{- define "wazuh.certificate.issuerRef" -}}
{{- $issuer := .Values.certificates.issuer -}}
group: cert-manager.io
{{- if $issuer.name }}
kind: {{ eq $issuer.type "ClusterIssuer" | ternary "ClusterIssuer" "Issuer" }}
name: {{ $issuer.name }}
{{- else }}
kind: Issuer
name: {{ include "wazuh.fullname" . }}-ca-issuer
{{- end }}
{{- end -}}

{{/*
Spec of a leaf certificate. dnsNames and ipAddresses are optional.
Usage: include "wazuh.certificate.spec" (dict "root" . "secretName" "admin-tls" "commonName" "admin"
         "extendedUsages" (list "client auth") "dnsNames" (list)) | nindent 2
*/}}
{{- define "wazuh.certificate.spec" -}}
{{- $certificates := .root.Values.certificates -}}
secretName: {{ .secretName }}
commonName: {{ .commonName }}
{{- with .dnsNames }}
dnsNames:
  {{- toYaml (uniq .) | nindent 2 }}
{{- end }}
{{- with .ipAddresses }}
ipAddresses:
  {{- toYaml . | nindent 2 }}
{{- end }}
subject:
  organizations:
    - {{ $certificates.subject.organization }}
  countries:
    - {{ $certificates.subject.country }}
  localities:
    - {{ $certificates.subject.locality }}
usages:
  - digital signature
  - key encipherment
  {{- toYaml .extendedUsages | nindent 2 }}
privateKey:
  algorithm: RSA
  encoding: PKCS8
  size: 2048
  rotationPolicy: Always
duration: {{ $certificates.duration }}
renewBefore: {{ $certificates.renewBefore }}
issuerRef:
  {{- include "wazuh.certificate.issuerRef" .root | nindent 2 }}
{{- end -}}

{{/*
Public dashboard hostname for SSO URL defaults: httpRoute.hostnames[0] when the dashboard is
exposed only through Gateway API, otherwise dashboard.ingress.host.
*/}}
{{- define "wazuh.dashboard.host" -}}
{{- $route := .Values.dashboard.httpRoute -}}
{{- if and $route.enabled (not .Values.dashboard.ingress.enabled) $route.hostnames -}}
{{- first $route.hostnames -}}
{{- else -}}
{{- .Values.dashboard.ingress.host -}}
{{- end -}}
{{- end -}}

{{/*
Public URL of the dashboard, empty when it has no public host.
*/}}
{{- define "wazuh.dashboard.url" -}}
{{- with include "wazuh.dashboard.host" . -}}
https://{{ . }}
{{- end -}}
{{- end -}}

{{/*
Non-empty when a BackendTLSPolicy must be rendered (dashboard serves HTTPS behind the HTTPRoute).
*/}}
{{- define "wazuh.dashboard.backendTLSPolicy.enabled" -}}
{{- if and .Values.dashboard.enabled .Values.dashboard.httpRoute.enabled .Values.dashboard.enable_ssl .Values.dashboard.httpRoute.backendTLSPolicy.enabled -}}
true
{{- end -}}
{{- end -}}

{{/*
SNI / verified certificate name the Gateway uses towards the dashboard.
*/}}
{{- define "wazuh.dashboard.backendTLSPolicy.hostname" -}}
{{- .Values.dashboard.httpRoute.backendTLSPolicy.hostname | default (printf "%s-dashboard.%s.svc" (include "wazuh.fullname" .) .Release.Namespace) -}}
{{- end -}}

{{/*
opensearch_dashboards.yml. dashboard.server.extraConf is merged last: the dashboard refuses a file with the
same key twice, so appending it would only allow settings that are not already here.
*/}}
{{- define "wazuh.dashboard.config" -}}
{{- $certs := "/usr/share/wazuh-dashboard/config/certs" -}}
{{- $oidc := .Values.dashboard.sso.oidc -}}
{{- $saml := .Values.dashboard.sso.saml -}}
{{- $authTypes := list -}}
{{- if $oidc.enabled }}{{ $authTypes = append $authTypes "openid" }}{{ end -}}
{{- if $saml.enabled }}{{ $authTypes = append $authTypes "saml" }}{{ end -}}
{{- if .Values.dashboard.basicAuth.enabled }}{{ $authTypes = append $authTypes "basicauth" }}{{ end -}}
{{- $config := dict
  "server.host" "0.0.0.0"
  "server.port" .Values.dashboard.service.httpPort
  "server.ssl.enabled" .Values.dashboard.enable_ssl
  "server.ssl.certificate" (printf "%s/dashboard.pem" $certs)
  "server.ssl.key" (printf "%s/dashboard-key.pem" $certs)
  "opensearch.hosts" (include "wazuh.indexer.url" .)
  "opensearch.ssl.verificationMode" "full"
  "opensearch.ssl.certificateAuthorities" (list (printf "%s/indexer-ca.pem" $certs))
  "opensearch.requestHeadersAllowlist" (list "securitytenant" "Authorization")
  "opensearch_security.multitenancy.enabled" false
  "opensearch_security.readonly_mode.roles" (list "kibana_read_only")
  "opensearch_security.cookie.password" "${WAZUH_DASHBOARD_COOKIE_PASSWORD}"
  "opensearch_security.cookie.ttl" 900000
  "opensearch_security.session.ttl" 900000
  "opensearch_security.session.keepalive" (not $saml.enabled)
  "opensearch_security.auth.type" $authTypes
  "opensearch_security.auth.multiple_auth_enabled" (gt (len $authTypes) 1)
  "uiSettings.overrides.defaultRoute" "/app/wz-home"
  "wazuh_ai_assistant.encryptionKey" "${WAZUH_DASHBOARD_ENCRYPTION_KEY}"
  "wazuh_check_updates.ctiRegistrationUiEnabled" true
  "wazuh_core.hosts" (dict "default" (dict
    "url" (printf "https://%s" (include "wazuh.fullname" .))
    "port" (include "wazuh.getPortByName" (dict "portName" "api" "ports" .Values.wazuh.master.service.ports) | int)
    "username" "wazuh-internal-client"
    "run_as" true
    "ca" (printf "%s/manager-ca.pem" $certs)))
-}}
{{- if $oidc.enabled -}}
{{- $config = merge $config (dict
  "opensearch_security.openid.connect_url" (required "dashboard.sso.oidc.url is required" $oidc.url)
  "opensearch_security.openid.logout_url" (required "dashboard.sso.oidc.logoutUrl is required" $oidc.logoutUrl)
  "opensearch_security.openid.base_redirect_url" (required "dashboard.sso.oidc.baseRedirectUrl is required" ($oidc.baseRedirectUrl | default (include "wazuh.dashboard.url" .)))
  "opensearch_security.openid.scope" $oidc.scope
  "opensearch_security.openid.client_id" "${OPENSEARCH_OIDC_CLIENT_ID}"
  "opensearch_security.openid.client_secret" "${OPENSEARCH_OIDC_CLIENT_SECRET}") -}}
{{- $button := $oidc.customizeLoginButton -}}
{{- if $button.enabled -}}
{{- $_ := set $config "opensearch_security.ui.openid.login.buttonname" $button.text -}}
{{- if $button.showImage -}}
{{- $_ := set $config "opensearch_security.ui.openid.login.brandimage" (required "dashboard.sso.oidc.customizeLoginButton.imageUrl is required" $button.imageUrl) -}}
{{- $_ := set $config "opensearch_security.ui.openid.login.showbrandimage" true -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- if $saml.enabled -}}
{{- $_ := set $config "server.xsrf.allowlist" (list
  "/_plugins/_security/saml/acs"
  "/_plugins/_security/saml/logout"
  "/_plugins/_security/api/authtoken"
  "/_opendistro/_security/saml/acs"
  "/_opendistro/_security/saml/acs/idpinitiated"
  "/_opendistro/_security/saml/logout"
  "/_opendistro/_security/api/authtoken") -}}
{{- end -}}
{{- toYaml (mergeOverwrite $config (.Values.dashboard.server.extraConf | default dict)) -}}
{{- end -}}

{{/*
Sysctl set if less then
*/}}
{{- define "wazuh.sysctlIfLess" -}}
CURRENT=`sysctl -n {{ .key }}`;
DESIRED="{{ .value }}";
if [ "$DESIRED" -gt "$CURRENT" ]; then
    sysctl -w {{ .key }}={{ .value }};
fi;
{{- end -}}

{{/*
Get a port from a ports array by name: the Service port, or another field such as targetPort
*/}}
{{- define "wazuh.getPortByName" -}}
{{- $portName := .portName -}}
{{- $field := .field | default "port" -}}
{{- range .ports -}}
{{- if eq .name $portName -}}
{{- get . $field -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Define serviceaccount names
*/}}
{{- define "wazuh.indexer.serviceAccountName" -}}
{{- if .Values.indexer.serviceAccount.create -}}
    {{ default (printf "%s-indexer" (include "wazuh.indexer.fullname" .)) .Values.indexer.serviceAccount.name }}
{{- else -}}
    {{ "default" }}
{{- end -}}
{{- end -}}

{{- define "wazuh.dashboard.serviceAccountName" -}}
{{- if .Values.dashboard.serviceAccount.create -}}
    {{ default (printf "%s-dashboard" (include "wazuh.fullname" .)) .Values.dashboard.serviceAccount.name }}
{{- else -}}
    {{ "default" }}
{{- end -}}
{{- end -}}

{{- define "wazuh.manager.serviceAccountName" -}}
{{- if .Values.wazuh.serviceAccount.create -}}
    {{ default (printf "%s-manager" (include "wazuh.fullname" .)) .Values.wazuh.serviceAccount.name }}
{{- else -}}
    {{ "default" }}
{{- end -}}
{{- end -}}

{{- define "wazuh.agent.serviceAccountName" -}}
{{- if .Values.agent.serviceAccount.create -}}
    {{ default (printf "%s-agent" (include "wazuh.fullname" .)) .Values.agent.serviceAccount.name }}
{{- else -}}
    {{ "default" }}
{{- end -}}
{{- end -}}

{{/*
CiliumNetworkPolicy ingress rules for the agent ports of a manager: open, or limited to the namespace and to
wazuh.loadBalancer.sourceCIDRs when the load balancer is enabled.
*/}}
{{- define "wazuh.manager.ciliumAgentIngress" -}}
{{- $loadBalancer := .Values.wazuh.loadBalancer -}}
{{- $ports := list -}}
{{- range include "wazuh.manager.agentPorts" . | fromYamlArray -}}
{{- $ports = append $ports (dict "port" (toString .port) "protocol" "TCP") -}}
{{- end -}}
{{- if and $loadBalancer.enabled .Values.webhookListener.enabled -}}
{{- $ports = append $ports (dict "port" (toString .Values.webhookListener.service.containerPort) "protocol" "TCP") -}}
{{- end -}}
{{- $toPorts := list (dict "ports" $ports) -}}
{{- if not $loadBalancer.enabled -}}
{{- toYaml (list (dict "toPorts" $toPorts)) -}}
{{- else if $loadBalancer.sourceCIDRs -}}
{{- toYaml (list
  (dict "fromEndpoints" (list (dict)) "toPorts" $toPorts)
  (dict "fromCIDR" $loadBalancer.sourceCIDRs "toPorts" $toPorts)) -}}
{{- else -}}
{{- toYaml (list (dict "fromEntities" (list "cluster") "toPorts" $toPorts)) -}}
{{- end -}}
{{- end -}}

{{/*
Render the DNS egress rule for CiliumNetworkPolicy.
Allows UDP/TCP port 53 to kube-dns and coredns pods in kube-system.
k8s:io.kubernetes.pod.namespace is the Cilium-injected label equivalent of the
namespaceSelector kubernetes.io/metadata.name restriction in standard NetworkPolicy.
*/}}
{{- define "wazuh.ciliumNetworkPolicy.dnsEgress" -}}
- toEndpoints:
    - matchLabels:
        k8s:io.kubernetes.pod.namespace: kube-system
        k8s-app: kube-dns
  toPorts:
    - ports:
        - port: "53"
          protocol: UDP
        - port: "53"
          protocol: TCP
      rules:
        dns:
          - matchPattern: "*"
- toEndpoints:
    - matchLabels:
        k8s:io.kubernetes.pod.namespace: kube-system
        k8s-app: coredns
  toPorts:
    - ports:
        - port: "53"
          protocol: UDP
        - port: "53"
          protocol: TCP
      rules:
        dns:
          - matchPattern: "*"
{{- end }}
