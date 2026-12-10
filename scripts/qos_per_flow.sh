#!/bin/bash
# 3.3.3 - QoS par flux. A lancer depuis la machine hote.
# Ryu     : sed '/OFPFlowMod(/,/)/s/)/, table_id=1)/' ryu/ryu/app/simple_switch_13.py > my_apps/qos_simple_switch_13_t1.py
#           ryu-manager ryu/ryu/app/rest_qos.py my_apps/qos_simple_switch_13_t1.py ryu/ryu/app/rest_conf_switch.py
# Mininet : mn --mac --switch ovsk,protocols=OpenFlow13 --controller remote,ip=172.19.0.2
#           mininet> sh ovs-vsctl set-manager ptcp:6632
SW=0000000000000001
A=http://localhost:8080

# adresse OVSDB du switch (conteneur Mininet)
curl -s -X PUT -d '"tcp:172.19.0.3:6632"' $A/v1.0/conf/switches/$SW/ovsdb_addr; echo
sleep 2
# s1-eth1 limite a 1 Mbit/s : file 0 (max 500 kbit/s), file 1 (min 800 kbit/s)
curl -s -X POST -d '{"port_name": "s1-eth1", "type": "linux-htb", "max_rate": "1000000", "queues": [{"max_rate": "500000"}, {"min_rate": "800000"}]}' $A/qos/queue/$SW; echo
# UDP vers h1:5002 -> file 1
curl -s -X POST -d '{"match": {"nw_dst": "10.0.0.1", "nw_proto": "UDP", "tp_dst": "5002"}, "actions":{"queue": "1"}}' $A/qos/rules/$SW; echo
curl -s $A/qos/rules/$SW | python3 -m json.tool

# Test (console Mininet) :
#   h1 iperf -s -u -p 5001 &   /   h1 iperf -s -u -p 5002 &
#   h2 iperf -c 10.0.0.1 -p 5001 -u -b 1M -t 10 &
#   h2 iperf -c 10.0.0.1 -p 5002 -u -b 1M -t 10 &
#   sh tc -s class show dev s1-eth1
