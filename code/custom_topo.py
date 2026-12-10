"""Topologie de l'enonce (Q.5) : trois switchs relies en triangle, un hote par switch.

Lancement :
  mn --custom custom_topo.py --topo customtopo \
     --controller remote,ip=172.19.0.2 --link tc --switch ovsk,protocols=OpenFlow13
"""
from mininet.topo import Topo


class CustomTopo(Topo):

    def __init__(self):
        Topo.__init__(self)

        # Switchs et hotes
        s1 = self.addSwitch('s1')
        s2 = self.addSwitch('s2')
        s3 = self.addSwitch('s3')
        h1 = self.addHost('h1')
        h2 = self.addHost('h2')
        h3 = self.addHost('h3')

        # Liens hote - switch (port 1 de chaque switch)
        self.addLink(h1, s1)
        self.addLink(h2, s2)
        self.addLink(h3, s3)

        # Liens entre switchs : ils forment une boucle
        self.addLink(s1, s2)
        self.addLink(s2, s3)
        self.addLink(s3, s1)   # a commenter pour supprimer la boucle (Q.8)


topos = {'customtopo': (lambda: CustomTopo())}
