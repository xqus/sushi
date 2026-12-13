# A language the install media preset (/etc/sushi/language) becomes this
# user's desktop language; the system step generated its locale.
code=
[[ -r /etc/sushi/language ]] && read -r code </etc/sushi/language
if [[ -n $code ]]; then
  "$SUSHI_PATH/bin/sushi-language" seed "$code" || echo "Could not set the preset language $code" >&2
fi
