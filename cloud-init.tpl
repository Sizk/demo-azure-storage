#cloud-config
# =============================================================================
# cloud-init para VM de demo:
#   1. Instala cifs-utils (cliente SMB)
#   2. Monta el Azure Files share en /mnt/azfiles
#   3. Lo añade a /etc/fstab para persistencia entre reinicios
#   4. Crea un fichero "desde-la-vm.txt" para verificación visual en el portal
# =============================================================================

package_update: true
packages:
  - cifs-utils

runcmd:
  # Crear directorios
  - mkdir -p /mnt/azfiles
  - mkdir -p /etc/smbcredentials

  # Guardar credenciales de forma segura (chmod 600)
  - |
    cat > /etc/smbcredentials/azfiles.cred <<EOF
    username=${storage_account_name}
    password=${storage_account_key}
    EOF
  - chmod 600 /etc/smbcredentials/azfiles.cred

  # Montar el share SMB
  - mount -t cifs //${storage_account_name}.file.core.windows.net/${share_name} /mnt/azfiles -o credentials=/etc/smbcredentials/azfiles.cred,serverino,nosharesock,actimeo=30

  # Persistir en fstab
  - |
    echo "//${storage_account_name}.file.core.windows.net/${share_name} /mnt/azfiles cifs credentials=/etc/smbcredentials/azfiles.cred,serverino,nosharesock,actimeo=30 0 0" >> /etc/fstab

  # Fichero de prueba para verificación visual (aparece en el portal Azure)
  - echo "Hola desde $(hostname) — Azure Files montado correctamente el $(date)" > /mnt/azfiles/desde-la-vm.txt
  - mkdir -p /mnt/azfiles/logs
  - echo "Esta carpeta simula logs compartidos entre instancias" > /mnt/azfiles/logs/README.txt
