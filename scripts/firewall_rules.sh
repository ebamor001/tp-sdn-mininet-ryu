#!/bin/bash
# 3.3.2 - Pare-feu (rest_firewall.py). A lancer depuis la machine hote.
# Ryu    : ryu-manager --verbose ryu/ryu/app/rest_firewall.py
# Mininet: mn --topo single,3 --mac --switch ovsk,protocols=OpenFlow13 --controller remote,ip=172.19.0.2
SW=0000000000000001
URL=http://localhost:8080/firewall/rules/$SW

curl -s -X PUT http://localhost:8080/firewall/module/enable/$SW; echo

# h2 <-> h3 : tout autorise ...
curl -s -X POST -d '{"nw_src": "10.0.0.2/32", "nw_dst": "10.0.0.3/32"}' $URL; echo
curl -s -X POST -d '{"nw_src": "10.0.0.3/32", "nw_dst": "10.0.0.2/32"}' $URL; echo
# ... sauf ICMP (DENY, priorite plus haute)
curl -s -X POST -d '{"nw_src": "10.0.0.2/32", "nw_dst": "10.0.0.3/32", "nw_proto": "ICMP", "actions": "DENY", "priority": "10"}' $URL; echo
curl -s -X POST -d '{"nw_src": "10.0.0.3/32", "nw_dst": "10.0.0.2/32", "nw_proto": "ICMP", "actions": "DENY", "priority": "10"}' $URL; echo
# h1 <-> h2 : ICMP seulement
curl -s -X POST -d '{"nw_src": "10.0.0.1/32", "nw_dst": "10.0.0.2/32", "nw_proto": "ICMP"}' $URL; echo
curl -s -X POST -d '{"nw_src": "10.0.0.2/32", "nw_dst": "10.0.0.1/32", "nw_proto": "ICMP"}' $URL; echo
# h1 -> h3 : ICMP seulement ; h3 -> h1 : aucune regle (tout bloque)
curl -s -X POST -d '{"nw_src": "10.0.0.1/32", "nw_dst": "10.0.0.3/32", "nw_proto": "ICMP"}' $URL; echo

curl -s $URL | python3 -m json.tool

# Suppression du blocage ICMP h2-h3 (rule_id 3 et 4) :
# curl -s -X DELETE -d '{"rule_id": "3"}' $URL
# curl -s -X DELETE -d '{"rule_id": "4"}' $URL
