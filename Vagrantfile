# -*- mode: ruby -*-
# vi: set ft=ruby :
#
# Practica LDAP paso a paso - José Enrique Castillo Goñi
# Red privada 192.168.57.0/24, dominio enrique.test
#   dns     -> 192.168.57.5  (BIND9)
#   negocio -> 192.168.57.7  (Apache2)
#   ldap    -> 192.168.57.8  (OpenLDAP)

Vagrant.configure("2") do |config|
  config.vm.box = "debian/bookworm64"

  config.vm.provider "virtualbox" do |vb|
    vb.memory = 512
    vb.cpus = 1
  end

  # Servidor DNS
  config.vm.define "dns" do |dns|
    dns.vm.hostname = "dns.enrique.test"
    dns.vm.network "private_network", ip: "192.168.57.5"
    dns.vm.provision "shell", name: "bind9", path: "provision/dns.sh"
  end

  # Servidor de negocio (web)
  config.vm.define "negocio" do |negocio|
    negocio.vm.hostname = "negocio.enrique.test"
    negocio.vm.network "private_network", ip: "192.168.57.7"
    negocio.vm.provision "shell", name: "apache-ldap", path: "provision/negocio.sh"
  end

  # Servidor LDAP
  config.vm.define "ldap" do |ldap|
    ldap.vm.hostname = "ldap.enrique.test"
    ldap.vm.network "private_network", ip: "192.168.57.8"
    ldap.vm.provision "shell", name: "slapd", path: "provision/ldap.sh"
  end
end
