#!/bin/bash
# Aprovisionamiento de la maquina dns: BIND9 con las zonas de enrique.test
set -e
export DEBIAN_FRONTEND=noninteractive

apt-get update -q
apt-get install -y -q bind9 bind9utils dnsutils

# Copiamos la configuracion de zonas del repositorio
cp /vagrant/files/dns/named.conf.local /etc/bind/named.conf.local
cp /vagrant/files/dns/db.enrique.test  /etc/bind/db.enrique.test
cp /vagrant/files/dns/db.192.168.57    /etc/bind/db.192.168.57

# Comprobamos la sintaxis antes de reiniciar
named-checkconf
named-checkzone enrique.test /etc/bind/db.enrique.test
named-checkzone 57.168.192.in-addr.arpa /etc/bind/db.192.168.57

systemctl restart named
systemctl enable named
