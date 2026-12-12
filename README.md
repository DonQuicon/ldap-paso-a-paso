# Configuración de un servidor LDAP paso a paso

Práctica de **Despliegue de Aplicaciones Web** (RA5): despliegue con Vagrant de un
servidor OpenLDAP y autenticación de Apache contra el directorio.

- **Alumno:** José Enrique Castillo Goñi
- **Dominio:** `enrique.test`
- **Base DN:** `dc=enrique,dc=test`

## Máquinas

| Máquina   | Nombre                 | IP             | Servicio        |
|-----------|------------------------|----------------|-----------------|
| `dns`     | `dns.enrique.test`     | 192.168.57.5   | BIND9           |
| `negocio` | `negocio.enrique.test` | 192.168.57.7   | Apache2         |
| `ldap`    | `ldap.enrique.test`    | 192.168.57.8   | OpenLDAP (slapd)|

Todas usan la caja `debian/bookworm64` y están en la red privada `192.168.57.0/24`.
