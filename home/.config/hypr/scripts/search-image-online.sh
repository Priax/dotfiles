#!/usr/bin/env bash

cd "$(dirname "$0")" || exit 1

region=$(./select-region.sh) || exit 0
page=$(mktemp --suffix=.html "$XDG_RUNTIME_DIR/lens-XXXXXX") || exit 1
trap 'rm -f "$page"' EXIT

image=$(grim -g "$region" -t jpeg - | base64 -w 0)

cat >"$page" <<HTML
<!doctype html>
<meta charset="utf-8">
<title>Google Lens</title>

<form action="https://lens.google.com/v3/upload" method="post" enctype="multipart/form-data">
    <input type="file" name="encoded_image" hidden>
</form>

<script>
    const bytes = Uint8Array.from(atob("$image"), c => c.charCodeAt(0));
    const files = new DataTransfer();

    files.items.add(new File([bytes], "region.jpg", { type: "image/jpeg" }));
    document.querySelector("input").files = files.files;
    document.forms[0].submit();
</script>
HTML

xdg-open "$page"
sleep 30
