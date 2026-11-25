{
  den.schema.host =
    { lib, ... }:
    {
      options.isWorkstation = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Whether this host is an interactive workstation (as opposed to a server). Desktop, audio, fonts, input
          devices and the GUI applications are only included on workstations; see `blazar.workstation`.
        '';
      };
    };
}
