#!/system/bin/sh

MODPATH=${0%/*}

# Enable GMS components
for USER in $(ls /data/user); do
 for SERVICE in $(cat "$MODPATH/gmslist"); do
  pm enable --user $USER "com.google.android.gms/$SERVICE" &> /dev/null
 done
done

# Remove GMS from battery optimization
dumpsys deviceidle whitelist +com.google.android.gms &> /dev/null

# Remove all module files after un-installation
rm -rf "$MODPATH"
