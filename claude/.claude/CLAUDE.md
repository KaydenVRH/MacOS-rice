# Kitty tab title

When starting a task, label this kitty tab with a short (2–4 word) name for it:

    sh ~/dotfiles/scripts/ktab.sh name "<label>"

Update it when the focus of the work clearly shifts. Hooks handle the state
icon (● working, ✓ done, ! needs input) and reset on session end; don't set
state yourself. Skip silently if not in kitty (the script no-ops).
