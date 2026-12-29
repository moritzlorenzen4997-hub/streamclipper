#!/bin/bash
# Holt Voxel Tools (MIT) in der geprüften Fassung nach godot/addons; behalten werden nur Linux und Android
set -e; cd "$(dirname "$0")/.."; mkdir -p addons; T=$(mktemp -d)
curl -fsSL --retry 3 -o $T/v.zip https://github.com/Zylann/godot_voxel/releases/download/v1.7x/GodotVoxelExtension.zip
echo "600737572a5e25541ba6f503e842a3717ba19afafa5474510a6ceff995a1d2d8  $T/v.zip" | sha256sum -c -; unzip -q $T/v.zip 'addons/zylann.voxel/*' -d $T
cd $T/addons/zylann.voxel/bin; ls | grep -v 'linux.*x86_64\|android' | xargs -r rm -r --; cd - > /dev/null; cp -r $T/addons/zylann.voxel addons/; ls -l addons/zylann.voxel/bin
