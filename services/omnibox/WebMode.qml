import QtQuick
import Quickshell.Io

import "../.."

// Direct-action web mode. It has no result rows: Enter resolves the query to
// a URL and hands it to the browser command from user.json. Pasting an image
// closes the omnibox immediately, then uploads in the background and opens the
// returned Google Lens URL when the upload finishes. Pasting text is left alone.
ServiceOmniboxMode {
    id: root

    modeId: "web"
    icon: "󰖟"
    placeholder: "Search web, enter a URL, or paste an image..."
    compact: true

    readonly property var cfg: Config

    signal imageSearchStarted
    signal imageSearchFinished(string url)

    property string pendingReverseUrl: ""
    property bool reverseSearching: false
    property bool checkingClipboard: false

    function targetUrl(value) {
        const input = String(value ?? "").trim();
        if (input.length === 0)
            return "";
        if (/^https?:\/\//i.test(input))
            return input;
        if (/^[^\s]+\.[^\s]+$/.test(input))
            return "https://" + input;
        const template = String(root.cfg.omnibox.webSearchUrl ?? "");
        if (template.indexOf("{}") < 0)
            return template + encodeURIComponent(input);
        return template.replace("{}", encodeURIComponent(input));
    }

    function activate(query) {
        const url = root.targetUrl(query);
        if (url.length === 0)
            return false;
        return ServiceExternalApps.openUrl(url, root.cfg.omnibox.browserCommand);
    }

    function clipboardHasImage(output) {
        const lines = String(output ?? "").split(/\r?\n/);
        for (const line of lines) {
            const type = line.split(";")[0].trim().toLowerCase();
            if (["image/png", "image/jpeg", "image/jpg", "image/webp", "image/gif", "image/bmp"].indexOf(type) >= 0)
                return true;
        }
        return false;
    }

    function reverseSearchClipboard() {
        if (root.reverseSearching || root.checkingClipboard)
            return;
        if (!root.cfg.omnibox.imageSearchUpload || root.cfg.omnibox.imageSearchHosts.length === 0)
            return;
        root.checkingClipboard = true;
        clipboardTypes.exec(["wl-paste", "--list-types"]);
    }

    function startReverseSearch() {
        root.checkingClipboard = false;
        if (root.reverseSearching)
            return;
        root.pendingReverseUrl = "";
        root.reverseSearching = true;
        root.imageSearchStarted();
        reverseProc.exec(["bash", "-c", root.reverseScript]);
    }

    readonly property string reverseScript: [
        'raw=$(mktemp) || exit 0',
        'jpg=$(mktemp --suffix=.jpg) || exit 0',
        "trap 'rm -f \"$raw\" \"$jpg\"' EXIT",
        'if ! wl-paste --type image/png > "$raw" 2>/dev/null || [ ! -s "$raw" ]; then',
        '  type=$(wl-paste --list-types 2>/dev/null | grep -m1 "^image/" || true)',
        '  [ -n "$type" ] || exit 0',
        '  type=${type%%;*}',
        '  case "$type" in image/png|image/jpeg|image/jpg|image/webp|image/gif|image/bmp) ;; *) exit 0 ;; esac',
        '  wl-paste --type "$type" > "$raw" 2>/dev/null || exit 0',
        '  [ -s "$raw" ] || exit 0',
        'fi',
        'if command -v magick >/dev/null 2>&1; then magick "$raw" -auto-orient -resize "900x900>" -quality 65 "jpg:$jpg" 2>/dev/null || exit 0;',
        'elif command -v convert >/dev/null 2>&1; then convert "$raw" -auto-orient -resize "900x900>" -quality 65 "jpg:$jpg" 2>/dev/null || exit 0;',
        'else cp "$raw" "$jpg"; fi',
        '[ -s "$jpg" ] || exit 0',
        'upload=""',
        ...(root.cfg.omnibox.imageSearchHosts.includes("catbox") ? ['upload=$(curl -fsS --max-time 20 -F "reqtype=fileupload" -F "fileToUpload=@$jpg" https://catbox.moe/user/api.php 2>/dev/null | tr -d "\\n") || upload=""'] : []),
        ...(root.cfg.omnibox.imageSearchHosts.includes("tmpfiles") ? ['if [ -z "$upload" ] || [ "$upload" = "null" ]; then upload=$(curl -fsS --max-time 20 -F "file=@$jpg" https://tmpfiles.org/api/v1/upload 2>/dev/null | jq -r ".data.url // empty" 2>/dev/null | sed "s#https://tmpfiles.org/#https://tmpfiles.org/dl/#") || upload=""; fi'] : []),
        ...(root.cfg.omnibox.imageSearchHosts.includes("uguu") ? ['if [ -z "$upload" ] || [ "$upload" = "null" ]; then upload=$(curl -fsS --max-time 20 -F "files[]=@$jpg" https://uguu.se/upload 2>/dev/null | jq -r ".files[0].url // empty" 2>/dev/null) || upload=""; fi'] : []),
        ...(root.cfg.omnibox.imageSearchHosts.includes("0x0") ? ['if [ -z "$upload" ] || [ "$upload" = "null" ]; then upload=$(curl -fsS --max-time 20 -F "file=@$jpg" -F "expires=1" https://0x0.st 2>/dev/null | tr -d "\\n") || upload=""; fi'] : []),
        '[ -n "$upload" ] && [ "$upload" != "null" ] || { echo "image upload failed (no working host)" >&2; exit 1; }',
        'encoded=$(python3 -c \'import sys,urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))\' "$upload") || exit 0',
        'printf "https://lens.google.com/uploadbyurl?url=%s\\n" "$encoded"'
    ].join("\n")

    Process {
        id: clipboardTypes

        stdout: StdioCollector {
            onStreamFinished: {
                const image = root.clipboardHasImage(text);
                root.checkingClipboard = false;
                if (image)
                    root.startReverseSearch();
            }
        }

        onExited: root.checkingClipboard = false
    }

    Process {
        id: reverseProc

        stdout: SplitParser {
            onRead: data => {
                const line = String(data).trim();
                if (/^https?:\/\//i.test(line))
                    root.pendingReverseUrl = line;
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const msg = String(text ?? "").trim();
                if (msg.length > 0)
                    console.warn("Reverse image search failed:", msg);
            }
        }

        onExited: code => {
            const url = root.pendingReverseUrl;
            root.pendingReverseUrl = "";
            root.reverseSearching = false;
            if (url.length > 0)
                root.imageSearchFinished(url);
            else if (code !== 0)
                console.warn("Reverse image search failed (exit " + code + ")");
        }
    }
}
