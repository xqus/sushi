echo "Hand Hermes Desktop the Sushi theme as a skin"

# Only the app Sushi installed under Install > AI follows the theme by itself.
# A Hermes the user set up some other way keeps whatever skin they chose.
sushi-pkg-present hermes-desktop || exit 0

# The same hand-over a fresh install does. A Hermes that is not ready or refuses
# the write is reported and done with there; only Sushi's own failures return.
sushi-theme-set-hermes --activate
