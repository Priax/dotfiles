{
  horloge: "clock",
  calendrier: "calendar",
  taches: "todo",
  note: "note",
  musique: "music",
  systeme: "system"
} as $names
| def rename_keys(f): (. // {}) | with_entries(select($names[.key]) | .key |= $names[.] | .value |= f);
{
  widgetsVisible: .visibles,
  widgets: [.widgets[]? | $names[.] // empty],
  positions: (.positions | rename_keys(.)),
  sizes: (.tailles | rename_keys(if type == "object" then { width: .largeur, height: .hauteur } | with_entries(select(.value)) else {} end)),
  note: (.note // ""),
  tasks: [.taches[]? | { text: .texte, done: .fait }],
  stickers: [.autocollants[]? | { id, path: .chemin, x, y, size: .taille, angle }]
}
