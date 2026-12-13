# Set default XCompose that is triggered with Shift + CapsLock
tee ~/.XCompose >/dev/null <<EOF
# Run sushi-restart-xcompose to apply changes

# Include fast emoji access
include "/usr/local/share/desktop/default/xcompose"

# Identification
<Multi_key> <space> <n> : "$SUSHI_USER_NAME"
<Multi_key> <space> <e> : "$SUSHI_USER_EMAIL"
EOF
