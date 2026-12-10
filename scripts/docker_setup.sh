#!/bin/bash
# Mise en place : deux conteneurs (Ryu et Mininet) sur un reseau Docker commun.
docker network create sdn-net
xhost +si:localuser:root            # pour ouvrir les xterm de Mininet
docker run -it --name ryu --network sdn-net -p 8080:8080 osrg/ryu /bin/bash
# dans un autre terminal :
# docker run -it --name mininet --network sdn-net --privileged -e DISPLAY \
#   -v /tmp/.X11-unix:/tmp/.X11-unix -v /lib/modules:/lib/modules iwaseyusuke/mininet
#
# Seances suivantes : docker start -ai ryu / docker start -ai mininet
# Terminal supplementaire : docker exec -it mininet /bin/bash
