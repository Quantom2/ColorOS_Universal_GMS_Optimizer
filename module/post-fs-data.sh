#!/system/bin/sh

MODPATH=${0%/*}

# Search and patch any conflicting modules (if present)
if [ -f "$MODPATH/conflict_flag" ]; then
 source "$MODPATH/pattern"
 export "PATTERN"

 MXML="$(find /data/adb/* -type f -iname "*.xml" -print)"
 for M in $MXML; do
  if grep -qE "$PATTERN" $"M" 2> /dev/null; then
   sed -i -E "/${PATTERN}/d" "$M"
  fi
 done

 rm -rf "$MODPATH/conflict_flag"
fi

# Mount all files manually
find "$MODPATH" -mindepth 2 -type f | while read -r file; do
    target_path="/${file#"$MODPATH"}"
    mount --bind "$file" "$target_path"
done
