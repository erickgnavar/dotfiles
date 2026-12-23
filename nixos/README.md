# NixOS setup

1. Install NixOS on the new machine first. This flake targets `x86_64-linux` and
   uses systemd-boot (UEFI). Keep the machine's generated
   `/etc/nixos/hardware-configuration.nix`; the flake imports it directly.

2. Clone the dotfiles as your regular user:

   ```sh
   git clone https://github.com/erickgnavar/dotfiles.git ~/dotfiles
   cd ~/dotfiles
   ```

   If Git is missing, clone from a temporary shell instead:

   ```sh
   nix-shell -p git
   git clone https://github.com/erickgnavar/dotfiles.git ~/dotfiles
   exit
   cd ~/dotfiles
   ```

3. Review `nixos/configuration.nix` for your machine, then run the same rebuild
   command as `nixos_run_install`:

   ```sh
   cd ~/dotfiles/nixos
   sudo nixos-rebuild --impure switch --flake .
   ```

   The flake uses the repo's `configuration.nix`. `--impure` lets it read the
   machine's `/etc/nixos/hardware-configuration.nix` directly.

4. Link the user dotfiles without `sudo`. If the script reports conflicts, back
   up the existing files and rerun it:

   ```sh
   cd ~/dotfiles
   bash ./setup.sh
   ```

   For later rebuilds, use `nixos_run_install` from Zsh.
