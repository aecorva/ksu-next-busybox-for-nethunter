#!/system/bin/sh
# post-fs-data.sh - create overlay symlinks for busybox and busybox_nh + fallback wrappers
LOG=/data/local/tmp/bb-debug.log
echo "=== post-fs-data.sh START ===" > $LOG
date >> $LOG

MODDIR=${0%/*}
BB="/data/adb/ksu/bin/busybox"
BMODDIR_X="$MODDIR/system/xbin"
BMODDIR_BIN="$MODDIR/system/bin"
BMODDIR_SYSROOT_BIN="$MODDIR/system_root/system/bin"   # try also system_root overlay if present

echo "MODDIR=$MODDIR" >> $LOG
echo "BB exists: $( [ -x "$BB" ] && echo yes || echo no )" >> $LOG

# ensure overlay dirs inside module (cover many overlay styles)
mkdir -p "$BMODDIR_X" 2>>"$LOG" || echo "mkdir BMODDIR_X failed" >> $LOG
mkdir -p "$BMODDIR_BIN" 2>>"$LOG" || echo "mkdir BMODDIR_BIN failed" >> $LOG
mkdir -p "$BMODDIR_SYSROOT_BIN" 2>>"$LOG" || echo "mkdir BMODDIR_SYSROOT_BIN failed" >> $LOG

echo "BMODDIR_X after mkdir: $(ls -ld "$BMODDIR_X" 2>/dev/null)" >> $LOG
echo "BMODDIR_BIN after mkdir: $(ls -ld "$BMODDIR_BIN" 2>/dev/null)" >> $LOG
echo "BMODDIR_SYSROOT_BIN after mkdir: $(ls -ld "$BMODDIR_SYSROOT_BIN" 2>/dev/null)" >> $LOG

if [ -x "$BB" ]; then
  # overlay xbin
  ln -sf "$BB" "$BMODDIR_X/busybox" 2>>"$LOG" || echo "overlay ln busybox xbin failed" >> $LOG
  ln -sf "$BB" "$BMODDIR_X/busybox_nh" 2>>"$LOG" || echo "overlay ln busybox_nh xbin failed" >> $LOG
  echo "overlay xbin:" >> $LOG
  ls -l "$BMODDIR_X" 2>>"$LOG" | sed -n '1,200p' >> $LOG

  # overlay system/bin
  ln -sf "$BB" "$BMODDIR_BIN/busybox" 2>>"$LOG" || echo "overlay ln busybox bin failed" >> $LOG
  ln -sf "$BB" "$BMODDIR_BIN/busybox_nh" 2>>"$LOG" || echo "overlay ln busybox_nh bin failed" >> $LOG
  echo "overlay bin:" >> $LOG
  ls -l "$BMODDIR_BIN" 2>>"$LOG" | sed -n '1,200p' >> $LOG

  # overlay system_root/system/bin (some ROMs)
  ln -sf "$BB" "$BMODDIR_SYSROOT_BIN/busybox" 2>>"$LOG" || echo "overlay ln busybox sysroot bin failed" >> $LOG
  ln -sf "$BB" "$BMODDIR_SYSROOT_BIN/busybox_nh" 2>>"$LOG" || echo "overlay ln busybox_nh sysroot bin failed" >> $LOG
  echo "overlay sysroot/bin:" >> $LOG
  ls -l "$BMODDIR_SYSROOT_BIN" 2>>"$LOG" | sed -n '1,200p' >> $LOG
else
  echo "BB missing, skip overlay ln" >> $LOG
fi

# Fallback: make wrapper in /data/local/bin (ensure visibility in PATH)
WRAPDIR="/data/local/bin"
mkdir -p "$WRAPDIR" 2>>"$LOG" || echo "mkdir wrapdir failed" >> $LOG

# wrapper for busybox
cat > "$WRAPDIR/busybox" <<'SH'
#!/system/bin/sh
exec /data/adb/ksu/bin/busybox "$@"
SH
chmod 0755 "$WRAPDIR/busybox" 2>>"$LOG" || true
echo "created wrapper $WRAPDIR/busybox" >> $LOG

# wrapper for busybox_nh
cat > "$WRAPDIR/busybox_nh" <<'SH'
#!/system/bin/sh
exec /data/adb/ksu/bin/busybox "$@"
SH
chmod 0755 "$WRAPDIR/busybox_nh" 2>>"$LOG" || true
echo "created wrapper $WRAPDIR/busybox_nh" >> $LOG

# Try to set SELinux context (best-effort)
if command -v chcon >/dev/null 2>&1; then
  chcon -h u:object_r:system_file:s0 "$BMODDIR_X/"* 2>>"$LOG" || true
  chcon -h u:object_r:system_file:s0 "$BMODDIR_BIN/"* 2>>"$LOG" || true
  chcon -h u:object_r:system_file:s0 "$BMODDIR_SYSROOT_BIN/"* 2>>"$LOG" || true
  chcon u:object_r:system_file:s0 "$WRAPDIR/busybox" 2>>"$LOG" || true
  chcon u:object_r:system_file:s0 "$WRAPDIR/busybox_nh" 2>>"$LOG" || true
  echo "chcon attempted" >> $LOG
else
  echo "chcon not available" >> $LOG
fi

# Extra checks for host visibility (write results to log)
echo "=== visibility checks ===" >> $LOG
echo "readlink /system/xbin/busybox: $(readlink -f /system/xbin/busybox 2>/dev/null || echo none)" >> $LOG
echo "readlink /system/bin/busybox: $(readlink -f /system/bin/busybox 2>/dev/null || echo none)" >> $LOG
echo "readlink /system/xbin/busybox_nh: $(readlink -f /system/xbin/busybox_nh 2>/dev/null || echo none)" >> $LOG
echo "readlink /system/bin/busybox_nh: $(readlink -f /system/bin/busybox_nh 2>/dev/null || echo none)" >> $LOG
echo "which busybox (host): $(which busybox 2>/dev/null || echo none)" >> $LOG
echo "which busybox_nh (host): $(which busybox_nh 2>/dev/null || echo none)" >> $LOG

# final status
echo "post-fs-data finished at $(date)" >> $LOG
echo "ls -l overlay xbin/bin/sysroot:" >> $LOG
ls -la "$BMODDIR_X" 2>>"$LOG" | sed -n '1,200p' >> $LOG
ls -la "$BMODDIR_BIN" 2>>"$LOG" | sed -n '1,200p' >> $LOG
ls -la "$BMODDIR_SYSROOT_BIN" 2>>"$LOG" | sed -n '1,200p' >> $LOG
echo "ls -l /data/local/bin:" >> $LOG
ls -la "$WRAPDIR" 2>>"$LOG" | sed -n '1,200p' >> $LOG
echo "=== end ===" >> $LOG

exit 0