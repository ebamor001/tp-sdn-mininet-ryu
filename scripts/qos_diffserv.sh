#!/bin/bash
# 3.3.3 - QoS avec DiffServ (deux switchs routeurs). A lancer depuis la machine hote.
# Ryu     : sed '/OFPFlowMod(/,/)/s/0, cmd/1, cmd/' ryu/ryu/app/rest_router.py > my_apps/qos_rest_router.py
#           ryu-manager ryu/ryu/app/rest_qos.py my_apps/qos_rest_router.py ryu/ryu/app/rest_conf_switch.py
# Mininet : mn --topo linear,2 --mac --switch ovsk,protocols=OpenFlow13 --controller remote,ip=172.19.0.2
#   mininet> sh ovs-vsctl set-manager ptcp:6632
#   mininet> h1 ip addr del 10.0.0.1/8 dev h1-eth0 ; h1 ip addr add 172.16.20.10/24 dev h1-eth0
#   mininet> h2 ip addr del 10.0.0.2/8 dev h2-eth0 ; h2 ip addr add 172.16.10.10/24 dev h2-eth0
#   mininet> h1 ip route add default via 172.16.20.1 ; h2 ip route add default via 172.16.10.1
S1=0000000000000001; S2=0000000000000002; A=http://localhost:8080

curl -s -X PUT -d '"tcp:172.19.0.3:6632"' $A/v1.0/conf/switches/$S1/ovsdb_addr; echo
sleep 2
# files sur s1-eth1 : 0 = best effort, 1 = AF3 (min 200 kbit/s), 2 = AF4 (min 500 kbit/s)
curl -s -X POST -d '{"port_name": "s1-eth1", "type": "linux-htb", "max_rate": "1000000", "queues": [{"max_rate": "1000000"}, {"min_rate": "200000"}, {"min_rate": "500000"}]}' $A/qos/queue/$S1; echo
# routage
curl -s -X POST -d '{"address": "172.16.20.1/24"}' $A/router/$S1; echo
curl -s -X POST -d '{"address": "172.16.30.10/24"}' $A/router/$S1; echo
curl -s -X POST -d '{"gateway": "172.16.30.1"}' $A/router/$S1; echo
curl -s -X POST -d '{"address": "172.16.10.1/24"}' $A/router/$S2; echo
curl -s -X POST -d '{"address": "172.16.30.1/24"}' $A/router/$S2; echo
curl -s -X POST -d '{"gateway": "172.16.30.10"}' $A/router/$S2; echo
# s1 (coeur) : classement selon le DSCP
curl -s -X POST -d '{"match": {"ip_dscp": "26"}, "actions":{"queue": "1"}}' $A/qos/rules/$S1; echo
curl -s -X POST -d '{"match": {"ip_dscp": "34"}, "actions":{"queue": "2"}}' $A/qos/rules/$S1; echo
# s2 (bordure) : marquage selon le port de destination
curl -s -X POST -d '{"match": {"nw_dst": "172.16.20.10", "nw_proto": "UDP", "tp_dst": "5002"}, "actions":{"mark": "26"}}' $A/qos/rules/$S2; echo
curl -s -X POST -d '{"match": {"nw_dst": "172.16.20.10", "nw_proto": "UDP", "tp_dst": "5003"}, "actions":{"mark": "34"}}' $A/qos/rules/$S2; echo

# Test (console Mininet) : serveurs UDP 5001-5003 sur h1, puis depuis h2 :
#   -b 1M vers 5001, -b 300K vers 5002, -b 600K vers 5003 (en parallele)
#   sh tc -s class show dev s1-eth1
