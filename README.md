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

## Puesta en marcha

La configuración de Apache lleva la contraseña de `ldap-reader` y no está en el
repositorio. Antes del primer `vagrant up` hay que crearla a partir de la plantilla:

```powershell
Copy-Item files/apache/ldap-auth.conf.example files/apache/ldap-auth.conf
# editar el fichero y sustituir CAMBIAR_POR_LA_CLAVE por la contraseña de ldap-reader
vagrant up
```

Las máquinas se aprovisionan en orden (`dns`, `negocio`, `ldap`) y al terminar la
salida de `ldap` muestra el árbol cargado. Comprobación rápida desde `negocio`:

```bash
curl -i -u jdoe http://negocio.enrique.test/privado/
```

Probado con `vagrant destroy -f && vagrant up`: las tres máquinas se levantan sin
errores, `/privado/` devuelve `200` con la contraseña correcta de `jdoe` y `401`
con una incorrecta.
