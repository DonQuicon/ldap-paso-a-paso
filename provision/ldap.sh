#!/bin/bash
# Aprovisionamiento de la maquina ldap: OpenLDAP (slapd) para enrique.test
set -e
export DEBIAN_FRONTEND=noninteractive

# Respuestas para slapd. Son las mismas que se dan a mano en
# "dpkg-reconfigure slapd" segun el enunciado.
respuestas_slapd() {
debconf-set-selections <<EOF
slapd slapd/no_configuration boolean false
slapd slapd/domain string enrique.test
slapd shared/organization string Empresa S.A.
slapd slapd/password1 password ldap
slapd slapd/password2 password ldap
slapd slapd/purge_database boolean false
slapd slapd/move_old_database boolean true
EOF
}

respuestas_slapd
apt-get update -q
apt-get install -y -q slapd ldap-utils

# Reconfiguramos para que la base quede como dc=enrique,dc=test.
# Debconf borra las contraseñas tras usarlas, asi que se vuelven a cargar.
respuestas_slapd
dpkg-reconfigure -f noninteractive slapd

# Carga del DIT. El orden importa: primero las OUs y despues lo que cuelga de ellas.
for f in unidades_organizativas grupos usuarios ldap-reader; do
  ldapadd -x -D "cn=admin,dc=enrique,dc=test" -w ldap \
    -f /vagrant/files/ldif/$f.ldif || echo "AVISO: no se pudo cargar $f.ldif"
done

# Arbol completo para comprobar en la salida de vagrant
ldapsearch -Q -LLL -Y EXTERNAL -H ldapi:/// -b "dc=enrique,dc=test" dn
