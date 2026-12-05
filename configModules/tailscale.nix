{ config, lib, ... }:

{
  services.tailscale = {
    enable = true;
    openFirewall = true;     
    useRoutingFeatures = "both";
    # pas d'exit node (jamais approuvé ; les sorties sont l'UDM, carbon et le Pi HA) ; pas de Tailscale SSH
    # (aucune règle ssh dans la politique : il bloquerait l'accès SSH zirconium <-> promethium par Tailscale)
    extraSetFlags = [ "--operator=${config.user}" "--advertise-exit-node=false" "--ssh=false" ];
  };  
    
  networking.firewall = {
    trustedInterfaces = ["tailscale0"];
    checkReversePath = "loose";
  };
}
