# dotfiles

Ma config: NixOS et Hyprland sur `faith`, macOS sur `sylvestre`. Nix gère presque tout, `dot` fait la
synchro git et ce que Nix ne gère pas.

## Organisation

```
flake.nix    les configs des machines et de la clé USB
nixos/       le système: faith/, hyprland.nix, cle-usb.nix
home.nix     le module home-manager commun aux deux machines
nix/         les modules home-manager, un par sujet, les devShells et les paquets maison (pkgs/)
home/        les fichiers de ~ (ex: home/.config/hypr)
firefox/     userChrome.css et user.js
dot, lib/    le script de synchro et son code
manifest     les fichiers que dot copie lui-même
packages/    listes de paquets hors Nix (brew, cargo, npm)
```

## Utilisation

```sh
dot status     # ce qui a changé
dot diff mime  # le détail, filtré sur « mime »
dot push       # machine → repo, commit, push
dot pull       # git pull, puis repo → machine
dot upgrade    # met tout à jour, puis dot push pour enregistrer les versions
dot clean      # fait de la place
dot defaults   # macOS: réglages système
```

`dot pull` refuse d'écraser un fichier modifié sur la machine. Le repo est public: `dot push` annule le
commit s'il trouve un secret.

## Nix

`dot pull` et `dot upgrade` activent la config. À la main:

```sh
sudo nixos-rebuild switch --flake ~/delivery/dotfiles#faith  # faith
home-manager switch                                          # Mac
```

- Un nouveau fichier doit passer par `git add`, sinon Nix ne le voit pas.
- nvim, kitty, fish, hypr, waybar, quickshell, mako… sont des liens directs vers le repo: pas besoin de
  switch.
- Un fichier géré par Nix ne doit pas être dans le manifest.

Les outils d'un seul type de projet sont dans un devShell: `aero`, `fast-filament`,
`haskell`, `puyorust`, `web` ou `zephyr`. direnv le charge tout seul si le projet a un `.envrc`.
Pour Haskell, lancer nvim depuis le shell, sinon il ne trouve pas HLS.

```sh
nix develop ~/delivery/dotfiles#haskell -c fish
```

## Sauvegarde

`sauvegarde` copie `~` (sauf les caches et autres exclusions, en tête du script), PostgreSQL, les volumes
Docker et les Wi-Fi sur un disque externe, chiffrés par restic. Un rappel s'affiche au bout de 14 jours.

```sh
sauvegarde init /run/media/$USER/NOM         # une seule fois
sauvegarde                                   # à chaque sauvegarde
sauvegarde restic snapshots                  # les sauvegardes présentes
sauvegarde restic restore latest --target ~  # tout remettre (remplace les fichiers actuels)
```

Garder le mot de passe ailleurs que sur la machine: sans lui, la sauvegarde est illisible. Après une
restauration, importer à la main ce qui est dans `~/sauvegarde-bases/`, puis supprimer ce dossier.

## Nouvelle machine

Sur NixOS, installer d'abord le système depuis la clé USB. `nixos/faith/installer.sh` efface les
partitions de `faith`: à adapter pour une autre machine. Ensuite, comme sur macOS:

```sh
curl -fsSL https://raw.githubusercontent.com/Priax/dotfiles/main/bootstrap.sh | bash
```

À refaire à la main, sauf si la sauvegarde est restaurée:

- les clés SSH et `~/.ssh/hosts`, les clés GPG;
- `~/.gitconfig` sur le Mac (git-lfs);
- Firefox: le lancer une fois pour créer le profil, puis refaire un switch.

## Hors de Nix

- Rouillo: binaire de github.com/Priax/Rouillo dans `~/.local/bin`, il se met à jour tout seul.
- FL Studio: `fl install <installeur.exe>`, avec l'installeur de l'archive Image-Line (forum), puis
  débloquer avec le compte et réinstaller les plugins tiers.
- osu!, Factorio et Android Studio: versions officielles, elles tournent grâce à `nix-ld`.
- Aseprite: par Steam.
- Soulseek et STM32CubeIDE.
