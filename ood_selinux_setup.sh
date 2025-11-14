#!/bin/bash
# ---------------------------------------------------------------------------
# Open OnDemand SELinux setup script
# Corrige contextos e booleans para permitir funcionamento do OOD com SELinux ativo
# Testado em RHEL / Oracle / Rocky / Alma Linux 9
# ---------------------------------------------------------------------------

echo "Iniciando configuração SELinux para Open OnDemand..."

# 1 Verificar se SELinux está ativo
SELINUX_STATUS=$(getenforce)
echo "SELinux status atual: $SELINUX_STATUS"
if [[ "$SELINUX_STATUS" == "Disabled" ]]; then
  echo "SELinux está desativado. Ative antes de rodar este script."
  exit 1
fi

# 2 Ativar booleans necessários para o Apache (OOD)
echo "Ajustando permissões lógicas (booleans)..."
for BOOL in httpd_can_network_connect httpd_can_network_relay httpd_can_network_connect_db \
            httpd_execmem httpd_use_nfs httpd_enable_homedirs httpd_read_user_content; do
  setsebool -P $BOOL on
done

# 3 Criar contextos SELinux corretos para diretórios do OOD
echo "Definindo contextos para diretórios do Open OnDemand..."

# Diretórios de leitura (conteúdo estático e configs)
semanage fcontext -a -t httpd_sys_content_t "/var/www/ood(/.*)?"
semanage fcontext -a -t httpd_sys_content_t "/etc/ood(/.*)?"

# Diretórios de escrita usados pelo OOD/nginx por usuário
semanage fcontext -a -t httpd_sys_rw_content_t "/var/lib/ondemand-nginx(/.*)?"
semanage fcontext -a -t httpd_sys_rw_content_t "/var/run/ondemand-nginx(/.*)?"

# Permitir sockets de comunicação local
semanage fcontext -a -t httpd_var_run_t "/var/run/ondemand-nginx(/.*)?"

# Aplicar contextos no sistema
echo "Aplicando contextos (restorecon)..."
restorecon -Rv /var/www/ood /etc/ood /var/lib/ondemand-nginx /var/run/ondemand-nginx

# 4 Reiniciar serviços principais
echo "Reiniciando serviços Apache e OnDemand..."
systemctl restart httpd 2>/dev/null || echo "httpd ainda não configurado."
systemctl restart ondemand-dex 2>/dev/null || true

# 5 Exibir resumo
echo
echo "Configuração SELinux para Open OnDemand concluída!"
echo "Verifique acesso em: http://localhost/"
echo
echo "Para checar se ainda há bloqueios, use:"
echo "  ausearch -m avc --success no | tail -n 20"
echo
