# TP SDN : Mininet, OpenFlow et Ryu

Compte rendu et code d'un TP de **Software-Defined Networking** réalisé en 3e année
(filière RSC, ENSEIRB-MATMECA) : émulation d'un réseau, analyse du protocole
OpenFlow et programmation d'un contrôleur SDN.

📄 **Rapport complet : [`rapport/Rapport_TP_SDN.pdf`](rapport/Rapport_TP_SDN.pdf)**

## Contenu du TP

| Partie | Ce qui a été fait | Résultat marquant |
|---|---|---|
| **Mininet** | Topologies par défaut, en arbre et personnalisée (triangle) | Une boucle de switchs provoque une tempête de diffusion : 270 939 messages au contrôleur, aucun ping |
| **OpenFlow** | Capture Wireshark du dialogue switch / contrôleur | Une fois les règles installées, le temps d'aller-retour passe de 4,4 ms à 0,26 ms |
| **STP** | Arbre couvrant calculé par Ryu | Un seul port bloqué supprime la boucle ; limites de convergence observées lors d'une panne |
| **Règles L2 / L3 / L4** | Programmation du contrôleur en Python | Apprentissage, duplication de trafic vers une sonde, redirection de port TCP, priorités et `hard_timeout` |
| **Pare-feu** | `rest_firewall` piloté par API REST | Politique de filtrage par sens et par protocole |
| **QoS** | Files d'attente par flux puis DiffServ | Le trafic prioritaire passe en entier sur un lien saturé |

## Architecture

Deux conteneurs Docker sur un réseau commun :

```
┌──────────────────────┐   OpenFlow 1.3 (TCP 6653)   ┌──────────────────────────┐
│  Ryu (osrg/ryu)      │ ◄─────────────────────────► │  Mininet                 │
│  172.19.0.2          │   OVSDB (TCP 6632, QoS)     │  (iwaseyusuke/mininet)   │
│  API REST : 8080     │ ◄─────────────────────────► │  172.19.0.3, Open vSwitch│
└──────────────────────┘                             └──────────────────────────┘
          ▲  REST (curl), interface web
          │
     machine hôte (WSL)
```

## Organisation du dépôt

```
.
├── rapport/
│   └── Rapport_TP_SDN.pdf
├── code/
│   ├── custom_topo.py         # topologie en triangle (Mininet)
│   ├── basic_switch_L2.py     # switch d'apprentissage avec installation de règles
│   ├── basic_switch_L3.py     # règles sur les adresses IP
│   ├── basic_switch_dup.py    # + duplication du trafic vers h3 (port miroir)
│   └── basic_switch_L4.py     # redirection TCP 6000 -> 5000, priorités, hard_timeout
└── scripts/
    ├── docker_setup.sh        # création des conteneurs
    ├── firewall_rules.sh      # règles du pare-feu (API REST)
    ├── qos_per_flow.sh        # QoS par flux
    └── qos_diffserv.sh        # QoS DiffServ (marquage DSCP)
```

## Lancer un exemple

```bash
# conteneur Ryu
ryu-manager code/basic_switch_L2.py

# conteneur Mininet
mn --topo single,3 --controller remote,ip=172.19.0.2 --switch ovsk,protocols=OpenFlow13
mininet> pingall
mininet> sh ovs-ofctl -O OpenFlow13 dump-flows s1
```

## Outils

Mininet · Open vSwitch · Ryu (Python) · OpenFlow 1.3 · Docker · Wireshark / tcpdump · iperf · curl

## Crédits

- Énoncé du TP : [tsylla/TP-SDN-5G-C-ITS](https://github.com/tsylla/TP-SDN-5G-C-ITS) (T. Sylla)
- Tutoriels QoS : [Ryu book – REST QoS](https://osrg.github.io/ryu-book/en/html/rest_qos.html)
- Les fichiers `basic_switch_*.py` partent du squelette fourni avec le TP, lui-même issu de `simple_switch_13.py` (Ryu, licence Apache 2.0).

---
Eya Ben Amor – ENSEIRB-MATMECA, 2026
