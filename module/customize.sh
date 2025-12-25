#!/system/bin/sh

set -x

# Check root implementation
ui_print "- Checking root implementation"
if [ "$BOOTMODE" ] && [ "$KSU" ]; then
  ui_print "- Installing from KernelSU app"
  ui_print "   KernelSU version: $KSU_KERNEL_VER_CODE (kernel) + $KSU_VER_CODE (ksud)"
  if [ "$(which magisk)" ]; then
    ui_print "   Multiple root implementation is NOT supported"
    abort    "   Aborting!"
  fi
elif [ "$BOOTMODE" ] && [ "$MAGISK_VER_CODE" ]; then
  ui_print "- Installing from Magisk app"
else
  ui_print "   Installation from recovery is NOT supported"
  ui_print "   Please install from Magisk / KernelSU app"
  abort    "   Do not install from Recovery!"
fi

# Check Android API
[ $API -ge 23 ] || abort "- Unsupported API version: $API"

# Abort if install on top
if [ -f "${MODPATH/_update/}/module.prop" ]; then
      touch "${MODPATH/_update/}/remove"
      ui_print "- Old instance found, removing and rebooting"
      ( sleep 10 && reboot )
      exit 1
fi

# Patch the XML and place the modified one to the original directory
ui_print "- Patching XML files"

APPS='com.google.android.gms com.google.android.googlequicksearchbox com.android.providers.media com.google.android.inputmethod.latin com.android.chrome com.google.android.apps.docs com.android.providers.partnerbookmarks com.google.android.gm com.google.android.feedback com.google.android.setupwizard com.android.vending' # com.google.android.gsf
LIST=$(echo "$APPS" | tr ' ' '|')
NULL="/dev/null"

PATTERN1="$(for APP in $APPS; do
echo "allow-unthrottled-location package=\"$APP\""
echo "allow-ignore-location-settings package=\"$APP\""
echo "allow-in-power-save package=\"$APP\""
echo "allow-in-power-save-except-idle package=\"$APP\""
echo "allow-in-data-usage-save package=\"$APP\""
echo "bg-restriction-exemption package=\"$APP\""
done)"
PATTERN2="$(for APP in $APPS; do
echo "<wl>$APP<" #/wl>, '/' there kept giving errors
done)"
PATTERN_R="$(echo "$PATTERN1" | tr '\n' '|')$(echo "$PATTERN2" | tr '\n' '|')"

PATTERN="${PATTERN_R%\|}"
ui_print "- Searching default XML files"
SXML="$(find /system_ext/* /system/* /product/* \
/vendor/* /my_bigball/* /my_product/* \
/my_carrier/* /my_preload/* /my_company/* \
/my_heytap/* /my_region/* /my_stock/* /odm/* \
-type f -iname '*.xml' -print)"

ui_print "- Checking ALL system XML files"
ui_print "- Please wait a few minutes"

SYS_XML="$(
for S in $SXML; do
if grep -qE "$LIST" $ROOT$S 2> $NULL; then
  if grep -qE "$PATTERN" $ROOT$S 2> $NULL; then
    echo "$S"
  fi
fi
done
)"

#debug
ui_print "- Found GMS-related configs in: 
$SYS_XML"
ui_print " "

# Find and patch conflicting system XML
for SX in $SYS_XML; do
mkdir -p "$(dirname ${MODPATH}${SX})"
cp -af "$ROOT$SX" "${MODPATH}${SX}"
ui_print "    [INFO]: Patching
>$SX<"
sed -i -E "/${PATTERN}/d" "$MODPATH/$SX"
# check if deleted
if grep -qE "$PATTERN" "$MODPATH/$SX" 2> $NULL; then
ui_print "   [ERROR]: Patch faied in
>$SX<"
else
ui_print " [SUCSESS]: Patch sucsessfull in
>$SX<"
fi
ui_print " "
done

# Search any conflicting modules (if present)
# Search conflicting XML files
ui_print "- Searching conflicting XML"
MXML="$(find /data/adb/* -type f -iname "*.xml" -print)"
for M in $MXML; do
if grep -qE "$PATTERN" $M; then
  echo "conflict" > "$MODPATH/conflict_flag"
  MOD="$(echo "$M" | cut -d/ -f5 )"
  MOD_NAME="$(cat "/data/adb/modules/$MOD/module.prop" | grep 'name=' | cut -d= -f2 )"
  ui_print "- Found conflict in: $MOD_NAME module"
fi
done

# Warn user
if [ -f "$MODPATH/conflict_flag" ]; then
  ui_print "   Conflicts found! Please reboot your phone"
  ui_print "   after install as soon as possible to fix them!"
fi

# Clear old GMS data on first install (should fix delayed incoming messages)
ui_print "- Clearing old GMS data"
cd /data/data
find . -type f -name '*gms*' -delete

# Final adjustment
ui_print "- Finalizing installation"

# Settings dir and file permission
ui_print "- Settings permissions"
set_perm_recursive $MODPATH 0 0 0755 0755

# Export values
echo "PATTERN='$PATTERN'" > "$MODPATH/pattern"
echo "LIST='$LIST'" > "$MODPATH/list"
echo "APPS='$APPS'" > "$MODPATH/apps"
echo "com.google.android.gms.auth.managed.admin.DeviceAdminReceiver
com.google.android.gms.mdm.receivers.MdmDeviceAdminReceiver" > "$MODPATH/gmslist"
