# Kernel 3.4 cannot represent per-ioctl allow lists (policy version 30).
# Keep regular allow rules and neverallow assertions.
/^[[:space:]]*\(allow\|neverallow\|auditallow\|dontaudit\)xperm[[:space:]]/ {
    :more
    /;/! {
        N
        b more
    }
    d
}
