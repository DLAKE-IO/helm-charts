{{/*
Fails the render on top of a Wazuh 4.x release, and otherwise with every problem in the values at once.
*/}}
{{- define "wazuh.validate" -}}
{{- $manager := lookup "apps/v1" "StatefulSet" .Release.Namespace (printf "%s-manager-master" (include "wazuh.fullname" .)) | toJson -}}
{{- $indexer := lookup "apps/v1" "StatefulSet" .Release.Namespace (printf "%s-indexer" (include "wazuh.indexer.fullname" .)) | toJson -}}
{{- if or (contains "/var/ossec/" $manager) (contains "/config/opensearch-security/" $indexer) -}}
{{- /* On its own: with "helm upgrade --reuse-values", the values below do not even exist. */ -}}
{{- fail (printf "\n\nThe namespace %q runs Wazuh 4.x, which Wazuh 5.x cannot upgrade in place. Install 5.x in another namespace, or\nuninstall the 4.x release first. See \"Migrating from chart 2.x\" in the chart README.\n" .Release.Namespace) -}}
{{- end -}}

{{- $values := .Values -}}
{{- $errors := list -}}
{{- $removed := dict
  "agent.apiCred" "agents enroll with the password in wazuh.authd"
  "agent.joinManager.agentsEvents" "use agent.joinManager.port"
  "agent.joinManager.apiPort" "use agent.joinManager.port"
  "agent.joinManager.scheme" "agents always use HTTPS"
  "agent.joinManager.workerHost" "use agent.joinManager.managerHost"
  "agent.service" "the agent serves nothing"
  "dashboard.cred" "use credentials.existingSecret or credentials.indexerKibanaserverPassword"
  "dashboard.sso.oidc.primary" "OIDC never blocks the other methods anymore"
  "dashboard.sso.saml.primary" "SAML always comes last, see dashboard.sso.saml.order"
  "indexer.config" "the image ships this configuration"
  "indexer.cred" "use credentials.existingSecret or credentials.indexerAdminPassword"
  "indexer.ldap.roleMappings.manageWazuhIndex" "the role no longer exists, use indexer.ldap.extraRoleMappings"
  "wazuh.apiCred" "use credentials.existingSecret, or credentials.managerApiPassword and credentials.managerWuiPassword"
  "wazuh.authd.enabled" "use wazuh.config.auth.use_password"
  "wazuh.emailNotification" "create notification channels in the dashboard"
  "wazuh.env" "use wazuh.master.additionalEnv and wazuh.worker.additionalEnv"
  "wazuh.fixPermissions" "the images set the ownership themselves"
  "wazuh.initContainer" "the manager image prepares the volume"
  "wazuh.internalOptions" "it never had an effect"
  "wazuh.key" "use credentials.existingSecret or credentials.clusterKey"
  "wazuh.localDecoder" "create decoders in the dashboard, under Ruleset management"
  "wazuh.localRules" "create rules in the dashboard, under Ruleset management"
  "wazuh.master.conf" "use wazuh.config"
  "wazuh.master.fsGroupChangePolicy" "the volumes no longer use an fsGroup"
  "wazuh.syslog_enable" "the manager has no syslog listener, collect syslog with an agent"
  "wazuh.worker.conf" "use wazuh.config"
  "wazuh.worker.fsGroupChangePolicy" "the volumes no longer use an fsGroup"
  "wazuh.worker.service" "use wazuh.agentService"
-}}
{{- range $path, $hint := $removed -}}
{{- $found := true -}}
{{- $value := $values -}}
{{- range splitList "." $path -}}
{{- if and (kindIs "map" $value) (hasKey $value .) -}}
{{- $value = index $value . -}}
{{- else -}}
{{- $found = false -}}
{{- $value = dict -}}
{{- end -}}
{{- end -}}
{{- if and $found (not (kindIs "invalid" $value)) -}}
{{- $errors = append $errors (printf "%s was removed in chart 3.0: %s" $path $hint) -}}
{{- end -}}
{{- end -}}

{{- range $path, $tag := dict
  "agent.images.tag" $values.agent.images.tag
  "dashboard.images.tag" $values.dashboard.images.tag
  "indexer.images.tag" $values.indexer.images.tag
  "wazuh.images.tag" $values.wazuh.images.tag
-}}
{{- if regexMatch "^v?4\\." (toString $tag) -}}
{{- $errors = append $errors (printf "%s is %v, but this chart only runs Wazuh 5.x" $path $tag) -}}
{{- end -}}
{{- end -}}

{{- range $key := list "indexerAdminPassword" "indexerKibanaserverPassword" "indexerManagerPassword" "managerApiPassword" "managerWuiPassword" -}}
{{- with get $values.credentials $key -}}
{{- $password := toString . -}}
{{- if not (and (regexMatch "^[A-Za-z0-9.,_+:@%^=~-]{12,64}$" $password) (regexMatch "[a-z]" $password) (regexMatch "[A-Z]" $password) (regexMatch "[0-9]" $password) (regexMatch "[^A-Za-z0-9]" $password)) -}}
{{- $errors = append $errors (printf "credentials.%s must have 12 to 64 characters from A-Z a-z 0-9 . , _ + : @ %% ^ = ~ - with a lowercase letter, an uppercase letter, a digit and a symbol" $key) -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- with $values.credentials.clusterKey -}}
{{- if not (regexMatch "^[A-Za-z0-9]{32}$" (toString .)) -}}
{{- $errors = append $errors "credentials.clusterKey must have exactly 32 characters from A-Z a-z 0-9" -}}
{{- end -}}
{{- end -}}
{{- with $values.credentials.dashboardCookiePassword -}}
{{- if lt (len (toString .)) 32 -}}
{{- $errors = append $errors "credentials.dashboardCookiePassword must have at least 32 characters" -}}
{{- end -}}
{{- end -}}
{{- with $values.credentials.dashboardEncryptionKey -}}
{{- if not (regexMatch "^[A-Za-z0-9+/]{43}=$" (toString .)) -}}
{{- $errors = append $errors "credentials.dashboardEncryptionKey must be 32 random bytes in base64 (openssl rand -base64 32)" -}}
{{- end -}}
{{- end -}}
{{- if and $values.wazuh.authd.pass (not $values.wazuh.authd.existingSecret) (lt (len (toString $values.wazuh.authd.pass)) 16) -}}
{{- $errors = append $errors "wazuh.authd.pass must have at least 16 characters" -}}
{{- end -}}

{{- if or $values.wazuh.enabled $values.dashboard.enabled -}}
{{- if eq (toString $values.indexer.enabled) (toString $values.externalIndexer.enabled) -}}
{{- $errors = append $errors "enable either indexer.enabled or externalIndexer.enabled" -}}
{{- end -}}
{{- if and $values.externalIndexer.enabled (not $values.externalIndexer.caSecret) -}}
{{- $errors = append $errors "externalIndexer.caSecret is required: the manager always verifies the indexer certificate" -}}
{{- end -}}
{{- end -}}

{{- if $values.indexer.enabled -}}
{{- $saml := $values.dashboard.sso.saml -}}
{{- $methods := dict "dashboard.basicAuth" $values.dashboard.basicAuth -}}
{{- range $name, $method := dict "dashboard.sso.oidc" $values.dashboard.sso.oidc "dashboard.sso.saml" $saml "indexer.ldap" $values.indexer.ldap -}}
{{- if $method.enabled -}}
{{- $_ := set $methods $name $method -}}
{{- end -}}
{{- end -}}
{{- $orders := dict -}}
{{- range $name, $method := $methods -}}
{{- $order := toString $method.order -}}
{{- with get $orders $order -}}
{{- $errors = append $errors (printf "%s.order and %s.order must differ: the indexer drops one of two methods with the same order" . $name) -}}
{{- end -}}
{{- $_ := set $orders $order $name -}}
{{- if and $saml.enabled (gt (int $method.order) (int $saml.order)) -}}
{{- $errors = append $errors (printf "dashboard.sso.saml.order must be higher than %s.order: the indexer tries no method after SAML" $name) -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- range $values.wazuh.master.service.ports -}}
{{- if has .name (list "agents-https" "agents-events" "registration" "cluster") -}}
{{- $errors = append $errors (printf "remove the port %q from wazuh.master.service.ports: wazuh.agentService serves the agent ports" .name) -}}
{{- end -}}
{{- end -}}

{{- if and $values.agent.enabled (not $values.wazuh.enabled) (not $values.agent.enrollmentTokenSecret) -}}
{{- $join := $values.agent.joinManager -}}
{{- if not $join.managerHost -}}
{{- $errors = append $errors "agent.joinManager.managerHost or agent.enrollmentTokenSecret is required when wazuh.enabled is false" -}}
{{- end -}}
{{- if and (has $join.tlsVerification (list "full" "certificate")) (not $join.caSecret) -}}
{{- $errors = append $errors (printf "agent.joinManager.caSecret is required when wazuh.enabled is false and agent.joinManager.tlsVerification is %q" $join.tlsVerification) -}}
{{- end -}}
{{- if not (or $values.wazuh.authd.existingSecret $values.wazuh.authd.pass) -}}
{{- $errors = append $errors "wazuh.authd.existingSecret or wazuh.authd.pass (the enrollment password of the remote manager) is required when wazuh.enabled is false" -}}
{{- end -}}
{{- end -}}

{{- if and $values.webhookListener.enabled (not $values.certificates.enabled) (not $values.webhookListener.tls.existingSecret) -}}
{{- $errors = append $errors "webhookListener needs certificates.enabled or webhookListener.tls.existingSecret" -}}
{{- end -}}

{{- if $errors -}}
{{- fail (printf "\n\n- %s\n" (join "\n- " $errors)) -}}
{{- end -}}
{{- end -}}
