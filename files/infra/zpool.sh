#!/usr/bin/env sh

# zpool create -f -o ashift=12 \
#     -O compression=lz4 \
#     -O xattr=sa \
#     -O acltype=posixacl \
#     -O relatime=on \
#     -O canmount=off \
#     tank nvme-xxxxxx
#zfs set canmount=off tank
zfs create -o mountpoint=/tank tank/data

zfs create tank/data/forgejo || true
zfs set recordsize=64k tank/data/forgejo
zfs set atime=off tank/data/forgejo

zfs create tank/data/forgejo-runner || true
zfs set recordsize=64k tank/data/forgejo-runner
zfs set atime=off tank/data/forgejo-runner
zfs set sync=disabled tank/data/forgejo-runner

zfs create tank/data/continuwuity || true
zfs set recordsize=16k tank/data/continuwuity
zfs set atime=off tank/data/continuwuity
zfs set compression=zstd tank/data/continuwuity

zfs create tank/data/continuwuity/media || true
zfs set recordsize=128k tank/data/continuwuity/media

zfs create tank/data/ntfy || true
zfs set recordsize=16k tank/data/ntfy
zfs set atime=off tank/data/ntfy
