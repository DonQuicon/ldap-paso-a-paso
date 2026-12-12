#!/bin/bash
# Aprovisionamiento de la maquina negocio: Apache2 con autenticacion LDAP en /privado
set -e
export DEBIAN_FRONTEND=noninteractive

apt-get update -q
apt-get install -y -q apache2 curl

# Usamos nuestro DNS (192.168.57.5) para resolver los nombres de enrique.test.
# Se hace despues de apt porque el DNS de la practica solo conoce nuestra zona.
printf 'search enrique.test\nnameserver 192.168.57.5\n' > /etc/resolv.conf
grep -q 'supersede domain-name-servers' /etc/dhcp/dhclient.conf || \
  echo 'supersede domain-name-servers 192.168.57.5;' >> /etc/dhcp/dhclient.conf

# Recurso protegido
install -d /var/www/html/privado
echo 'Acceso validado mediante LDAP.' > /var/www/html/privado/index.html

# Configuracion LDAP. El fichero con la contraseña no esta en Git:
# hay que crearlo a partir de la plantilla antes de hacer vagrant up.
CONF=/vagrant/files/apache/ldap-auth.conf
if [ ! -f "$CONF" ]; then
  echo "ERROR: falta $CONF (copia ldap-auth.conf.example y pon la clave de ldap-reader)"
  exit 1
fi
cp "$CONF" /etc/apache2/conf-available/ldap-auth.conf
chmod 600 /etc/apache2/conf-available/ldap-auth.conf

a2enmod ldap authnz_ldap
a2enconf ldap-auth
apache2ctl configtest
systemctl restart apache2
