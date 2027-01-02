{ config, pkgs, ... }:

{
  # Printing
  services.printing = {
    enable = true;
    drivers = with pkgs; [
      gutenprint # Canon, Epson and many older models
      foomatic-db-ppds # generic PCL/PostScript and many brands
      brlaser # Brother lasers
      ptouch-driver # Brother label printers
      hplip # HP
      foo2zjs # low-cost HP, Konica Minolta and Samsung lasers
      splix # Samsung/Xerox SPL lasers
      samsung-unified-linux-driver
      epson-escpr
      epson-escpr2
      cnijfilter2 # Canon Pixma
      postscript-lexmark
    ];
    listenAddresses = [ "localhost:631" ];
    allowFrom = [ "localhost" ];
    browsing = false;
    defaultShared = false;
    openFirewall = false;
    browsed.enable = false;
  };
  
  programs.system-config-printer.enable = true;
  
  # Scanner
  hardware.sane = {
    enable = true;
    brscan4 = {
      enable = true;
      netDevices = {
        brother = {
          model = "MFC-7860DW";
          nodename = "Brother-MFC-7860DW";
        };
      };
    };
  };
  
  services.ipp-usb.enable = true;
  
  # Both
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
    settings.publish = {
      disable-publishing = false;
      disable-user-service-publishing = false;
      publish-addresses = true;
    };
  };
  
  users.users.${config.user}.extraGroups = [ "scanner" "lp" ];

  environment.systemPackages = with pkgs; [ 
    # Printing
    system-config-printer
    # Scanner
    simple-scan
  ];
}
