#!/usr/bin/env bash
set -euo pipefail

p5=/dev/disk/by-partuuid/f1b03e6c-44ba-4aab-9e71-f99a28b9ae31
p6=/dev/disk/by-partuuid/62d8941b-eb21-419c-bb40-f023d46c7a91
p7=/dev/disk/by-partuuid/c0f753a5-285c-4370-915a-30d4e450aca6
esp=/dev/disk/by-uuid/8A5B-3807
opts=compress=zstd:1,noatime

[[ $EUID == 0 ]] || { echo "à lancer avec sudo" >&2; exit 1; }
for p in $p5 $p6 $p7 $esp; do
    [[ -b $p ]] || { echo "introuvable: $p" >&2; exit 1; }
done

lsblk -o NAME,SIZE,FSTYPE,LABEL $p5 $p6 $p7
read -rp "Ces trois partitions vont être effacées. Écrivez EFFACER: " reponse
[[ $reponse == EFFACER ]] || exit 1

read -rsp "Phrase LUKS: " phrase; echo
read -rsp "Encore une fois: " encore; echo
[[ -n $phrase && $phrase == "$encore" ]] || { echo "phrases différentes ou vides" >&2; exit 1; }

wipefs -a $p5 $p6 $p7
mkfs.fat -F 32 -n BOOT $p5
for p in p6 p7; do
    printf %s "$phrase" | cryptsetup luksFormat -q "${!p}" -
    printf %s "$phrase" | cryptsetup open --allow-discards "${!p}" "faith-$p" -
done
mkfs.btrfs -L faith /dev/mapper/faith-p7 /dev/mapper/faith-p6

mkdir -p /mnt
mount /dev/mapper/faith-p7 /mnt
btrfs subvolume create /mnt/root /mnt/home /mnt/nix
umount /mnt

mount -o subvol=root,$opts /dev/mapper/faith-p7 /mnt
mkdir -p /mnt/{home,nix,boot,efi}
mount -o subvol=home,$opts /dev/mapper/faith-p7 /mnt/home
mount -o subvol=nix,$opts /dev/mapper/faith-p7 /mnt/nix
mount -o umask=0077 $p5 /mnt/boot
mount -o umask=0077 $esp /mnt/efi
findmnt -R /mnt
