# dotfiles

Ma config sur Fedora et macOS: bash, fish, git, nvim, kitty, docker…
Synchronisée par `dot`, sauf une partie gérée par home-manager (Nix), voir [Nix](#nix).

## Organisation

```
manifest     les fichiers suivis, un par ligne (dossier si la ligne finit par /)
dot          le script de synchro
lib/         son code: common, sync, packages, install, nvim (+ nvim_maint.lua), upgrade, clean
home/        copie de ~           (ex: home/.config/fish/config.fish)
system/      copie de /, en sudo  (ex: system/etc/docker/daemon.json)
firefox/     copie du profil Firefox par défaut (ex: firefox/chrome/userChrome.css)
packages/    listes de paquets: linux/ (dnf, flatpak…), macos/ (brew…)
flake.nix    les configs home-manager (priax@faith, priax@sylvestre), la config NixOS, le
             devShell zephyr et les paquets maison
home.nix     le module commun, qui importe ceux de nix/
nix/         partout: fonts, packages, nix (nix.conf), git, ssh, shell
             Linux: scripts (fl, krita-bureau, sauvegarde), fcitx, kde, firefox
             NixOS seulement: outils
             pkgs/ (paquets maison: udev-hid-bpf, correctif hid-bpf-ack05)
nixos/       la config NixOS de faith, en préparation (testée en VM)
```

## Utilisation

```sh
dot status     # ce qui a changé
dot diff mime  # le détail, filtré sur « mime »
dot push       # machine → repo, commit, push
dot pull       # git pull, puis repo → machine et plugins nvim
dot upgrade    # met tout à jour
dot clean      # fait de la place
dot defaults   # macOS: réglages système (aussi lancé par dot install)
dot tablette   # Fedora: correctif de la télécommande XP-Pen, à relancer après un nouveau noyau
               # si elle ne marche plus
```

`dot pull` sauvegarde dans `~/dotfiles_backup/` ce qu'il remplace. Il refuse d'écraser un fichier
modifié sur la machine: il faut d'abord le pousser avec `dot push`. Ensuite il installe les plugins
nvim aux versions de `lazy-lock.json`, et les parsers et paquets Mason qui manquent.

`dot upgrade` met à jour les paquets système (dnf et flatpak, ou brew), kitty et
JetBrainsMono Nerd Font, Rust et les outils cargo, Haskell (versions recommandées par ghcup), Node (dernière LTS
via fnm), les paquets npm globaux, Deno, et dans nvim les plugins, parsers et paquets Mason. Il
met aussi à jour `flake.lock`, puis lance `home-manager switch`. Si `lazy-lock.json` ou `flake.lock` a
changé, il faut ensuite faire `dot push`.

`dot clean` vide sans demander les caches, qui se re-téléchargent (dnf/brew, npm, yarn, pip, go,
cargo, ghcup, miniatures, logs de nvim), et retire les plugins sortis de la config nvim. Pour le
reste, il montre ce qu'il compte supprimer et demande:

- paquets devenus inutiles (`dnf autoremove`, `brew autoremove`);
- versions de GHC, HLS, cabal et stack inactives, et stores cabal des GHC désinstallés;
- versions de Node qu'aucun alias fnm ni `.nvmrc` n'utilise;
- parsers et paquets Mason absents de la config nvim;
- journaux système, corbeille, images Docker/Podman;
- sauvegardes de `dot apply` de plus de 30 jours.

Les dossiers du manifest sont copiés en miroir dans les deux sens: `dot apply` retire aussi de la
machine ce qui n'est plus dans le repo (après sauvegarde), sauf les fichiers exclus comme
`vmlinux.h`.

Le repo est public. `dot push` annule le commit s'il trouve un secret (ses propres motifs, puis
`gitleaks`). Il passe aussi à `shellcheck` les scripts (`dot`, `lib/`, `bootstrap.sh`, et dans
`home/.local/bin/`: `fl`, `krita-bureau`, `sauvegarde`, `stack`, `stack-ghc-snapshot`) et demande confirmation
si quelque chose ressort.

## Le manifest

- Suivre un nouveau fichier: l'ajouter au manifest, puis `dot push`.
- Fichier propre à un OS: `# linux` ou `# macos` en fin de ligne; à une distribution: `# fedora`
  ou `# nixos`. Sous NixOS, `dot` saute dnf, SELinux, l'installation de Nix et `dot tablette`, et
  `dot pull`/`dot upgrade` lancent `nixos-rebuild switch` à la place de `home-manager switch`.
- Fichier du profil Firefox (Mac seulement): `firefox:chemin`, le dossier du profil est retrouvé
  dans `profiles.ini`.
- Un fichier géré par home-manager ne doit pas être dans le manifest: les deux se battraient.

## Nix

home-manager gère:

- `.clang-format`, `.gdbinit`, `~/.config/git/ignore`, `~/.config/nix/nix.conf`;
- git (`nix/git.nix`), ssh (`nix/ssh.nix`) et le shell (`nix/shell.nix`: variables, `PATH`, `.bashrc`,
  et `.zprofile` et `.zshenv` sur Mac);
- les polices Daydream et TexMaths;
- les paquets de `nix/packages.nix`: nil, nixfmt, statix (Nix dans nvim), lazygit, ripgrep, fd,
  shellcheck;
- sur Linux, `fl`, `krita-bureau` et `sauvegarde` (sources dans `home/.local/bin/`), et le `.desktop` du
  raccourci Krita;
- sur Linux, fcitx5 comme méthode de saisie de KWin (la seule clé `InputMethod` de `kwinrc`),
  et sur Fedora l'autostart d'imsettings masqué (il ne gère pas Plasma);
- sur Linux, kitty comme terminal de KDE, l'autostart de kalendarac masqué et le micro anti-écho de
  PipeWire (`nix/kde.nix`);
- sur Linux, les liens `chrome/` et `user.js` du profil Firefox par défaut vers `firefox/` du repo. Sur
  une nouvelle machine, lancer Firefox une fois pour créer le profil, puis refaire un `switch`;
- les liens `~/.config/nvim`, `kitty` et `fish` vers le repo (`mkOutOfStoreSymlink`): les modifications
  arrivent directement dans le repo, sans `dot save`;
- un nettoyage hebdomadaire du store (`nix.gc`, générations de plus de 14 jours).

Le devShell `zephyr` (zephyr-nix) apporte le SDK Zephyr (cible ARM), west, cmake, ninja et
openocd, avec `ZEPHYR_BASE` sur `~/zephyrproject/zephyr`:
`nix develop ~/delivery/dotfiles#zephyr -c fish`.

```sh
home-manager build    # vérifie sans rien activer
home-manager switch   # active (~/.config/home-manager est un lien vers ce repo)
nix flake update      # avance les versions de flake.lock, puis switch et dot push
nix-collect-garbage -d  # retire les anciennes générations du store
```

Un `switch` est nécessaire après chaque changement de `home.nix`, de `nix/` ou d'un fichier qu'ils
copient (ex: `home/.local/bin/fl`). Les fichiers dans `~` sont des liens en lecture seule vers
`/nix/store`: on modifie le repo, pas `~`.

Prendre un fichier jusque-là suivi par `dot`: l'ajouter dans `nix/`, le retirer du manifest,
`git add`, puis `home-manager switch -b bak` (sinon un fichier identique déjà présent est laissé
en place), et supprimer le `.bak`.

## Sauvegarde

Ce qui ne peut pas aller dans un repo public (clés SSH, données de Krita et FL Studio, bases
PostgreSQL et MariaDB) est copié et chiffré par restic sur un disque externe, sous Linux:

```sh
ls /run/media/$USER                          # le nom du disque
sauvegarde init /run/media/$USER/NOM         # une seule fois, choisir le mot de passe
sauvegarde                                   # à chaque sauvegarde
sauvegarde restic snapshots                  # les sauvegardes présentes
sauvegarde restic restore latest --target ~  # tout remettre (remplace les fichiers actuels)
```

Les chemins sauvegardés sont dans `~/.config/sauvegarde/liste` (non suivi, mais sauvegardé lui
aussi). Après une restauration, les bases sont dans `~/sauvegarde-bases/`, à importer à la main. Sans
le mot de passe, la sauvegarde est illisible: le garder ailleurs que sur la machine.

## Nouvelle machine

```sh
curl -fsSL https://raw.githubusercontent.com/Priax/dotfiles/main/bootstrap.sh | bash
```

Même commande sur Fedora et macOS (sur Mac, Homebrew est installé d'abord). Avant, ajouter dans
`flake.nix` une config `utilisateur@machine` pour la nouvelle machine. Le script installe:

- git, rsync, gitleaks, fish, nvim, kitty et JetBrainsMono Nerd Font;
- Nix (Fedora: le paquet, la règle SELinux du socket et `nix-daemon.socket`; Mac: l'installeur
  officiel), puis lance `home-manager switch`, qui apporte la partie [Nix](#nix);
- ce dont la config nvim a besoin (go, npm, tree-sitter, ImageMagick,
  ffmpeg…);
- par leur script officiel: Rust (les toolchains de `rustup.txt`), Haskell via ghcup (+ cabal-fmt
  si on veut), fnm et la dernière LTS de Node, Deno, et kitty sur Linux;
- les paquets npm globaux de `npm-global.txt`, dans `~/.local` (sans sudo, voir
  `NPM_CONFIG_PREFIX` dans `nix/shell.nix`);
- les dépôts dnf de `dnf-repos.txt` (RPM Fusion, docker-ce), puis les paquets de
  `packages/<os>/`, après confirmation;
- sur Linux, l'ajout au groupe `pipewire` pour l'audio temps réel (après reconnexion,
  `ulimit -r` doit afficher 70).

Il déploie les configs, prépare nvim (plugins, parsers, paquets Mason) et propose de passer à fish.
Pour vérifier nvim ensuite: `:checkhealth configs`.

Pas suivi, à refaire à la main:

- les clés SSH et les blocs `Host`, dans `~/.ssh/hosts` (inclus par le `~/.ssh/config` de
  `nix/ssh.nix`);
- les clés GPG: copier `~/.gnupg`, ou `gpg --export-secret-keys` puis `gpg --import`;
- `~/.gitconfig`, pour ce qui est propre à une machine (git-lfs sur le Mac): la config commune est
  dans `nix/git.nix`, et git lit `~/.gitconfig` après elle.
- la touche du raccourci KDE qui amène Krita sur le bureau 4 (Linux). La commande « Ouvrir /
  Bouger sur Krita » est posée par home-manager: Paramètres système → Clavier → Raccourcis, lui
  donner <kbd>Meta+Ctrl+Alt+K</kbd>. Le bouton de la télécommande qui envoie ce raccourci est
  déjà réglé par `kcminputrc`.

## Applis à installer soi-même

Ni paquet ni installeur scriptable:

- Aseprite
- Soulseek
- Anki
- STM32CubeIDE
- wrk
- Vesktop
- Olympus
- rouillo: binaire de la dernière release de github.com/Priax/Rouillo, dans `~/.local/bin`. Il se
  met à jour tout seul, donc il reste hors de Nix.
- FL Studio: prendre l'installeur dans l'archive Image-Line (forum, « FL Studio Installer
  Archive »), puis `fl install <installeur.exe>`. Ensuite, débloquer avec le compte Image-Line et
  réinstaller les plugins tiers (Waves Central, aussi avec `fl install`).

## Applis installées, données à copier

Installées par `dnf.txt`, mais leurs données ne sont pas suivies par `dot`:

- Steam: se reconnecter et retélécharger les jeux (ou copier `~/.local/share/Steam/steamapps`).
- Krita: réglages, brosses et ressources, remis par la [sauvegarde](#sauvegarde) (`~/.local/share/krita`
  et `~/.config/kritarc`).
  Outil Remplir (Paramètres de l'outil): Seuil 40, Combler l'écart 3 px, Lissage coché,
  Dilater/contracter 2 px avec le bouton « Arrêter l'agrandissement au pixel le plus sombre »
  activé. Sans ça, le seau laisse des liserés blancs le long des traits.
