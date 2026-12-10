"""3.2.3 - Regles de niveau 4 : redirection TCP 6000 -> 5000, regle prioritaire et hard_timeout."""
from ryu.base import app_manager
from ryu.controller import ofp_event
from ryu.controller.handler import CONFIG_DISPATCHER, MAIN_DISPATCHER
from ryu.controller.handler import set_ev_cls
from ryu.ofproto import ofproto_v1_3
from ryu.lib.packet import packet
from ryu.lib.packet import ethernet
from ryu.lib.packet import ether_types
from ryu.lib.packet import ipv4


class SimpleSwitch13(app_manager.RyuApp):
    OFP_VERSIONS = [ofproto_v1_3.OFP_VERSION]

    def __init__(self, *args, **kwargs):
        super(SimpleSwitch13, self).__init__(*args, **kwargs)
        self.mac_to_port = {}

    # Connexion d'un switch : regle table-miss (+ regles proactives)
    @set_ev_cls(ofp_event.EventOFPSwitchFeatures, CONFIG_DISPATCHER)
    def switch_features_handler(self, ev):
        datapath = ev.msg.datapath
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser

        # table-miss : tout paquet inconnu est envoye au controleur
        match = parser.OFPMatch()
        actions = [parser.OFPActionOutput(ofproto.OFPP_CONTROLLER,
                                          ofproto.OFPCML_NO_BUFFER)]
        self.add_flow(datapath, 0, match, actions)

        # 3.2.3 Q.29 : redirection TCP 6000 -> 5000 vers h1
        match1 = parser.OFPMatch(eth_type=ether_types.ETH_TYPE_IP, ip_proto=6,
                                 ipv4_dst="10.0.0.1", tcp_dst=6000)
        actions1 = [parser.OFPActionSetField(tcp_dst=5000),
                    parser.OFPActionOutput(1)]
        self.add_flow(datapath, 100, match1, actions1)
        # sens retour : reponse de h1 (port 5000) -> remise sur 6000, vers h2
        match2 = parser.OFPMatch(eth_type=ether_types.ETH_TYPE_IP, ip_proto=6,
                                 ipv4_src="10.0.0.1", tcp_src=5000)
        actions2 = [parser.OFPActionSetField(tcp_src=6000),
                    parser.OFPActionOutput(2)]
        self.add_flow(datapath, 100, match2, actions2)

        # Q.30-31 : regle large et prioritaire qui masque la redirection,
        # supprimee automatiquement apres 10 s (hard_timeout)
        match = parser.OFPMatch(eth_type=ether_types.ETH_TYPE_IP, ipv4_dst="10.0.0.1")
        actions = [parser.OFPActionOutput(1)]
        self.add_flow(datapath, 10000, match, actions, hard_timeout=10)

    # Construction et envoi d'un FLOW_MOD
    def add_flow(self, datapath, priority, match, actions, buffer_id=None, hard_timeout=0):
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser
        inst = [parser.OFPInstructionActions(ofproto.OFPIT_APPLY_ACTIONS,
                                             actions)]
        if buffer_id:
            mod = parser.OFPFlowMod(datapath=datapath, buffer_id=buffer_id,
                                    priority=priority, match=match,
                                    instructions=inst, hard_timeout=hard_timeout)
        else:
            mod = parser.OFPFlowMod(datapath=datapath, priority=priority,
                                    match=match, instructions=inst, hard_timeout=hard_timeout)
        datapath.send_msg(mod)

    # Paquet inconnu remonte par le switch (PACKET_IN)
    @set_ev_cls(ofp_event.EventOFPPacketIn, MAIN_DISPATCHER)
    def _packet_in_handler(self, ev):
        msg = ev.msg
        datapath = msg.datapath
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser
        in_port = msg.match['in_port']

        pkt = packet.Packet(msg.data)
        eth = pkt.get_protocols(ethernet.ethernet)[0]
        if eth.ethertype == ether_types.ETH_TYPE_LLDP:
            return
        dst = eth.dst
        src = eth.src

        dpid = datapath.id
        self.mac_to_port.setdefault(dpid, {})
        self.logger.info("packet in %s %s %s %s", dpid, src, dst, in_port)

        # apprentissage : MAC source -> port d'entree
        self.mac_to_port[dpid][src] = in_port

        if dst in self.mac_to_port[dpid]:
            out_port = self.mac_to_port[dpid][dst]
        else:
            out_port = ofproto.OFPP_FLOOD

        actions = [parser.OFPActionOutput(out_port)]

        # 3.2.2 : regle de niveau 3 (adresses IP)
        if out_port != ofproto.OFPP_FLOOD:
            if eth.ethertype == ether_types.ETH_TYPE_IP:
                ip = pkt.get_protocol(ipv4.ipv4)
                match = parser.OFPMatch(eth_type=ether_types.ETH_TYPE_IP,
                                        ipv4_src=ip.src, ipv4_dst=ip.dst)
                if msg.buffer_id != ofproto.OFP_NO_BUFFER:
                    self.add_flow(datapath, 1, match, actions, msg.buffer_id)
                    return
                else:
                    self.add_flow(datapath, 1, match, actions)

        # renvoi du paquet par le controleur (PACKET_OUT)
        data = None
        if msg.buffer_id == ofproto.OFP_NO_BUFFER:
            data = msg.data
        out = parser.OFPPacketOut(datapath=datapath, buffer_id=msg.buffer_id,
                                  in_port=in_port, actions=actions, data=data)
        datapath.send_msg(out)
