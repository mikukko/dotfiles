directories=(
  "$HOME/Desktop"
  "$HOME/Documents"
  "$HOME/Downloads"
  "$HOME/Movies"
  "$HOME/Music"
  "$HOME/Pictures"
  "$HOME/Public"
  "/Applications"
)

for dir in "${directories[@]}"; do
  [[ -f "$dir/.localized" ]] && rm -f "$dir/.localized"
  echo "removed $dir localized"
done

