#!/system/bin/sh

MODPATH=${0%/*}

# Wait until boot completed
logcat -v brief | grep -m 1 'android.intent.action.USER_PRESENT'
sleep 60

(
# Check conflicts until next reboot
source "$MODPATH/pattern"
export "PATTERN"
# Search conflicting XML files
MXML="$(find /data/adb/* -type f -iname "*.xml" -print)"
for M in $MXML; do
if grep -qE "$PATTERN" $M; then
  echo "conflict" > "$MODPATH/conflict_flag"
fi
done
exit 0
)

(
# Disable GMS components
for USER in $(ls /data/user); do
 for SERVICE in $(cat "$MODPATH/gmslist"); do
  pm disable --user $USER "com.google.android.gms/$SERVICE" &> /dev/null
 done
done

source "$MODPATH/apps"
export "APPS"
# Add GMS and other programs to battery optimization
for APP in $APPS; do
 dumpsys deviceidle whitelist -$APP &> /dev/null
done
exit 0
)
