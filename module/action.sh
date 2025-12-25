#!/system/bin/sh

MODPATH=${0%/*}

# Search and patch any conflicting modules (if present)
if [ -f "$MODPATH/list" ]; then
 source "$MODPATH/list"
 export "LIST"
else
 LIST="com.google.android.gms"
fi

OPT="$(dumpsys deviceidle whitelist | grep -E "$LIST" | cut -d, -f2)"
[ -z $OPT ] && echo " Apps Optimized" ||
echo " Apps Not Optimized "

sleep 10 && exit 0