# Documentación de la integración Apache + OpenLDAP

**Autor:** José Enrique Castillo Goñi · **Dominio:** `enrique.test` · **Base DN:** `dc=enrique,dc=test`

En este documento explico cómo he montado el servidor OpenLDAP, cómo está organizado el
directorio y cómo Apache valida a los usuarios contra él para proteger la ruta `/privado`.
Las contraseñas no aparecen en este documento: en los ficheros del repositorio solo hay
hashes `{SSHA}` y la configuración de Apache con la clave en claro está fuera de Git.

## 1. Infraestructura

| Máquina   | FQDN                   | IP           | Función                                   |
|-----------|------------------------|--------------|-------------------------------------------|
| `dns`     | `dns.enrique.test`     | 192.168.57.5 | BIND9, zona directa e inversa             |
| `negocio` | `negocio.enrique.test` | 192.168.57.7 | Apache2, usa 192.168.57.5 como DNS        |
| `ldap`    | `ldap.enrique.test`    | 192.168.57.8 | OpenLDAP (`slapd`) y `ldap-utils`         |

Las tres se definen en el `Vagrantfile` sobre `debian/bookworm64` y cada una tiene su
script de aprovisionamiento en `provision/`:

- `provision/dns.sh`: instala BIND9 y copia `files/dns/` (zona `enrique.test` con los
  registros `dns`, `negocio` y `ldap`, y zona inversa `57.168.192.in-addr.arpa`).
- `provision/ldap.sh`: instala `slapd` con las respuestas del `dpkg-reconfigure`
  (dominio `enrique.test`, organización `Empresa S.A.`) y carga los LDIF.
- `provision/negocio.sh`: instala Apache, apunta el resolver a `192.168.57.5`, crea
  `/var/www/html/privado/index.html` y activa la configuración LDAP.

## 2. Estructura del directorio (DIT)

```
dc=enrique,dc=test
├── cn=ldap-reader            (cuenta de servicio para Apache)
├── ou=Usuarios
│   └── uid=jdoe              (inetOrgPerson, posixAccount, shadowAccount)
└── ou=Grupos
    └── cn=webusers           (posixGroup, gidNumber 2000, memberUid: jdoe)
```

Ficheros en `files/ldif/`, en el orden en que se cargan:

1. `unidades_organizativas.ldif`: las OUs `Usuarios` y `Grupos`.
2. `grupos.ldif`: el grupo `webusers`. `memberUid` guarda el `uid` como texto, no un DN,
   así que se puede cargar antes de que exista el usuario.
3. `usuarios.ldif`: el usuario `jdoe` (`uidNumber 1001`, `gidNumber 2000`,
   `mail jdoe@enrique.test`). La contraseña está como hash `{SSHA}` generado con `slappasswd`.
4. `ldap-reader.ldif`: la cuenta `cn=ldap-reader,dc=enrique,dc=test`
   (`organizationalRole` + `simpleSecurityObject`), también con hash `{SSHA}`.

Cada fichero se carga con el administrador:

```bash
ldapadd -x -D "cn=admin,dc=enrique,dc=test" -W -f /vagrant/files/ldif/<fichero>.ldif
```

Comprobaciones realizadas (capturas en `capturas/`):

- `ldapsearch -Q -LLL -Y EXTERNAL -H ldapi:/// -b "dc=enrique,dc=test"` muestra la base y,
  al final, el árbol completo (capturas 01 y 11).
- `ldapwhoami -x -D "uid=jdoe,ou=Usuarios,dc=enrique,dc=test"` devuelve el DN de `jdoe` con
  la contraseña buena y `ldap_bind: Invalid credentials (49)` con una mala (captura 06).
- Con la cuenta `ldap-reader` se puede buscar a `jdoe` y leer `memberUid` de `webusers`
  usando las ACL por defecto de Debian (capturas 09 y 10).

## 3. Configuración de Apache

Fichero `/etc/apache2/conf-available/ldap-auth.conf` (plantilla en
`files/apache/ldap-auth.conf.example`):

```apache
<Location "/privado">
    AuthType Basic
    AuthName "Acceso LDAP"
    AuthBasicProvider ldap
    AuthLDAPURL "ldap://192.168.57.8:389/ou=Usuarios,dc=enrique,dc=test?uid?sub?(objectClass=inetOrgPerson)"
    AuthLDAPBindDN "cn=ldap-reader,dc=enrique,dc=test"
    AuthLDAPBindPassword "********"
    AuthLDAPGroupAttribute memberUid
    AuthLDAPGroupAttributeIsDN off
    Require ldap-group cn=webusers,ou=Grupos,dc=enrique,dc=test
</Location>
```

### 3.1 La URL LDAP

`ldap://192.168.57.8:389/ou=Usuarios,dc=enrique,dc=test?uid?sub?(objectClass=inetOrgPerson)`

| Parte                                | Significado                                                        |
|--------------------------------------|--------------------------------------------------------------------|
| `ldap://192.168.57.8:389`            | Servidor y puerto (también vale `ldap.enrique.test`, que resuelve nuestro DNS) |
| `ou=Usuarios,dc=enrique,dc=test`     | Base de búsqueda: solo se buscan usuarios dentro de esta OU        |
| `uid`                                | Atributo que se compara con el nombre que escribe el usuario       |
| `sub`                                | Alcance: toda la rama por debajo de la base                        |
| `(objectClass=inetOrgPerson)`        | Filtro: solo entradas que sean personas                            |

### 3.2 La cuenta de consulta

Apache no entra con el administrador. Primero se conecta como `ldap-reader`
(`AuthLDAPBindDN` / `AuthLDAPBindPassword`), busca el DN que corresponde al `uid`
introducido y después hace un *bind* con ese DN y la contraseña que ha escrito el
usuario. Si el bind falla, responde `401`. La cuenta solo lee, no tiene permisos de escritura.

### 3.3 Autorización por grupo

- `Require ldap-group cn=webusers,...`: además de autenticarse, el usuario tiene que
  pertenecer a `webusers`.
- `AuthLDAPGroupAttribute memberUid` y `AuthLDAPGroupAttributeIsDN off`: la pertenencia
  se comprueba buscando el nombre de usuario (`jdoe`) en `memberUid`, no su DN, porque
  `posixGroup` guarda los miembros así.

### 3.4 Activación

```bash
sudo chmod 600 /etc/apache2/conf-available/ldap-auth.conf
sudo a2enmod ldap authnz_ldap
sudo a2enconf ldap-auth
sudo apache2ctl configtest
sudo systemctl reload apache2
```

El fichero queda con permisos `600` porque lleva la clave de `ldap-reader`. Por el mismo
motivo `files/apache/ldap-auth.conf` está en `.gitignore` y en el repositorio solo se sube
la plantilla con un marcador.

## 4. Pruebas de acceso web

```bash
curl -i -u jdoe http://negocio.enrique.test/privado/
```

- Contraseña correcta: `HTTP/1.1 200 OK` y el texto `Acceso validado mediante LDAP.` (captura 13).
- Contraseña incorrecta: `HTTP/1.1 401 Unauthorized` con `WWW-Authenticate: Basic realm="Acceso LDAP"` (captura 14).

Además he comprobado el despliegue desde cero con `vagrant destroy -f && vagrant up`:
las tres máquinas se levantan sin errores y las pruebas dan `200` y `401` (capturas 15 y 16).

## 5. Limitaciones

- Se usa HTTP y LDAP sin TLS para centrarse en la integración. En producción habría que
  usar HTTPS y LDAPS o StartTLS.
- La clave de `ldap-reader` está en claro en la configuración de Apache; solo es aceptable
  en el laboratorio.
- Las ACL por defecto de Debian dejan leer el directorio a cualquier usuario autenticado,
  así que no es una configuración de mínimo privilegio.
