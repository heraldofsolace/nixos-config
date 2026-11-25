{ den, lib, ... }:
let
  # Forwards each aspect's `aliases` class content into home-manager's `home.shellAliases`, so an alias lives next
  # to the program it belongs to (`blazar.vcs.aliases.g = "git";`) instead of in one shell's alias table. fish turns
  # them into abbreviations through its own `preferAbbrs`.
  aliasesForwarder =
    { aspect-chain }:
    den.batteries.forward {
      each = [ "homeManager" ];
      fromClass = _: "aliases";
      intoClass = lib.id;
      intoPath = _: [
        "home"
        "shellAliases"
      ];
      fromAspect = _: lib.head aspect-chain;
    };
in
{
  den.classes.aliases = { };

  den.default.includes = [ aliasesForwarder ];
}
