# Mi 3 TD (pisces) storage tools

Build from a LineageOS 18.1 tree with the Android 21 ARM static libraries
in NDK r21 and the tree's Clang toolchain. Run these commands from the
device tree.

    python3 -B tools/layout/test_plan.py
    python3 -B tools/layout/build.py "$ANDROID_BUILD_TOP" /tmp/pisces-zips

Use TWRP for pisces. The ZIPs contain an ARM planner and a shell installer.
They do not contain any handset IDs or donor GPTs. The planner operates on
snapshots. Only the two WIPE installers contain a block-device write stage.

1. Back up the device, including the GPT and user files, to another machine.
   Check the backup hashes. Use reliable power and charge to at least 50%.
2. Install `pisces-universal-check-ONLY.zip`. It reads the primary and backup
   GPTs and checks the kernel's partition map. Its temporary snapshot in
   /tmp is a copy of sectors 1 through 8 followed by the final 33 sectors.
   Copy it off-device before rebooting. This raw snapshot has a different
   format from an sgdisk backup. It does not contain user files.
3. READY means APP already occupies 4096 MiB and the other boundaries match.
   Skip repartitioning. Verify filesystems separately, especially after an
   interrupted format. A repeated install targeting the current layout does
   not format anything.
4. SPLIT, MERGED and LEGACY can use `pisces-universal-expand-4GiB-WIPE.zip`
   directly. APP becomes 4096 MiB, AP1 8 MiB, CAC 384 MiB, and UDA extends
   through the original last usable sector. The separate STO entry is removed.
5. Only for a return to the original split layout, install
   `pisces-universal-restore-stock-28-WIPE.zip`. APP and AP1 become 640 MiB
   each, CAC 384 MiB, UDA 3584 MiB and STO uses the remaining space.
   The disk and existing partition GUIDs stay local to the device. A newly
   created STO partition gets a new GUID. No backup file is needed as input.
6. Install a single WIPE ZIP at a time from /tmp or USB OTG. Both directions
   erase both systems, cache, user data and internal storage. Do not queue
   a ROM or the other ZIP. After DONE, reboot to recovery manually, check
   the layout and filesystems, then install the desired ROM separately.

Both WIPE packages seed the new userdata filesystem with media/0 owned by
media_rw (1023:1023, mode 0770). This lets TWRP bind /sdcard and export
internal storage over MTP after the recovery reboot, before Android's first
boot. The installer tests mke2fs directory import in RAM before writing
the partition table. It does not modify an existing target filesystem.

The preflight requires matching CRCs, GPT copies, identifiers, partition
types, names, protected p1–p23 boundaries, and kernel start/size information.
Only the standard split layout and contiguous merged layouts with recognizable
APP, AP1, CAC and UDA are eligible. A changed protected partition, unknown
layout or nonstandard large APP causes a stop. Check the recovery log and
keep power connected if a write or format fails. Never restore a donor GPT.

The host tests cover synthetic 16 and 64 GB geometries. Hardware validation
on one capacity does not establish hardware support for all eMMC variants.

The default battery threshold is 50%. For supervised bench testing only,
the nonpersistent recovery property `pisces.layout.powered=1` allows a
lower charge level (12–49%) with USB online, a present and healthy battery,
charging status, positive average current, temperature of 5–42 °C, voltage
of at least 3.70 V and average voltage of at least 3.75 V. The installer
checks power before the warning and again before writing. A power loss
during repartitioning can still leave the device unbootable.

On a 16 GB Mi 3 TD with TWRP 3.7.0_9-1 the merged layout was restored to
28 factory partitions, then expanded to 4 GiB. Both steps were checked
after rebooting recovery against the original layout references. The
primary and backup GPTs and the formatted filesystems passed validation.
A second restore and expansion cycle verified the mounts and a 4 MiB
MTP round trip after each recovery reboot. The 64 GB geometry has only
been tested with synthetic snapshots.
