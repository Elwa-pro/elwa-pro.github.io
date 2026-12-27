# Routage OSPF et DNS Anycast sous Debian

> Projet réalisé sur des VM VMware pendant ma formation **Administrateur système DevOps** (titre professionnel niveau 6, M2i). Auteur : Wahid EL MAGAES.

## Résumé
Trois routeurs Debian 13 échangent leurs routes avec **OSPF** (FRRouting). Ils sont reliés en triangle : si un lien tombe, le trafic prend l'autre chemin. Derrière deux d'entre eux, deux serveurs **DNS Unbound** partagent la même adresse, `10.0.0.1` (Anycast). Un client utilise une seule adresse DNS, et OSPF l'envoie vers le serveur le plus proche.

## Architecture
![Schéma](img/schema.png)

| Réseau | Relie |
|---|---|
| 192.168.1.0/24 | PC 1 et routeur 1 |
| 192.168.2.0/24 | routeur 2 et serveur 1 |
| 192.168.3.0/24 | routeur 3 et serveur 2 |
| 192.168.100.0/24 | routeurs 1 et 2 |
| 192.168.101.0/24 | routeurs 1 et 3 |
| 192.168.102.0/24 | routeurs 2 et 3 |
| 10.0.0.1/32 | adresse DNS commune aux deux serveurs |

## Configurations

| Machine | Fichiers |
|---|---|
| Routeurs | [`routeur1`](routeur1/frr.conf), [`routeur2`](routeur2/frr.conf), [`routeur3`](routeur3/frr.conf) |
| Serveur 1 | [`frr.conf`](serveur1/frr.conf), [`unbound.conf`](serveur1/unbound.conf), [`interfaces.lo`](serveur1/interfaces.lo) |
| Serveur 2 | [`frr.conf`](serveur2/frr.conf), [`unbound.conf`](serveur2/unbound.conf), [`interfaces.lo`](serveur2/interfaces.lo) |

Trois choix à connaître :
- **Les serveurs parlent aussi OSPF.** C'est ce qui permet à chacun d'annoncer `10.0.0.1` au routeur voisin.
- **Une seule route est redistribuée.** La liste `ANYCAST` ne laisse passer que `10.0.0.1/32`, pour ne pas annoncer autre chose par erreur.
- **`ens33` est passive sur le routeur 1.** Il n'y a que des postes de ce côté, donc aucun voisin OSPF à y chercher.

## Vérifications
Sur le routeur 1, les deux voisins sont établis :
```
routeur1# show ip ospf neighbor
Neighbor ID     State        Address         Iface
192.168.2.254   Full/Backup  192.168.100.2   ens37
192.168.3.254   Full/DR      192.168.101.2   ens38
```
Le réseau entre les routeurs 2 et 3 a bien deux chemins :
```
routeur1:~$ ip route
192.168.2.0/24   via 192.168.100.2 dev ens37  ospf
192.168.3.0/24   via 192.168.101.2 dev ens38  ospf
192.168.102.0/24 ospf
                 via 192.168.100.2 dev ens37
                 via 192.168.101.2 dev ens38
```

## Limites
- **Jusqu'à 40 secondes avant la bascule.** OSPF attend 40 s sans réponse avant de déclarer un voisin perdu. Piste : `ip ospf dead-interval 4` et `ip ospf hello-interval 1` sur les liens entre routeurs.
- **Unbound n'est pas surveillé.** Si le service s'arrête alors que le serveur reste allumé, `10.0.0.1` est toujours annoncée et les requêtes se perdent. Il faudrait retirer l'adresse quand le DNS ne répond plus.
- **OSPF sans authentification.** Une machine branchée sur un de ces réseaux pourrait annoncer de fausses routes. À protéger avec une clé avant toute mise en production.

## Reproduire
1. Cinq VM Debian 13 et un poste client, avec les réseaux du tableau.
2. Sur les routeurs et les serveurs : `apt install -y frr`, puis `ospfd=yes` dans `/etc/frr/daemons`.
3. Sur les routeurs, activer le routage : `sysctl -w net.ipv4.ip_forward=1`.
4. Copier chaque `frr.conf` dans `/etc/frr/`, puis `systemctl restart frr`.
5. Sur les serveurs : `apt install -y unbound`, ajouter `interfaces.lo` à `/etc/network/interfaces` et copier `unbound.conf` dans `/etc/unbound/`.
6. Depuis le client : `dig @10.0.0.1 debian.org`.
