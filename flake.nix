{
  description = "Driftline, a desktop shell for Hyprland";
  # сам нічого не тягне: пакети беруться з nixpkgs твоєї системи
  outputs = { self }: {
    nixosModules.default = ./nix/module.nix;
    nixosModules.driftline = ./nix/module.nix;
  };
}
