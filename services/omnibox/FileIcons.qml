pragma Singleton

import Quickshell

// Static file-type mapping for omnibox file results. Every lookup is a pure
// table read: no processes, timers, settings or filesystem access.
// The first table column is a legacy theme name kept for reference only; the
// omnibox renders the glyph column directly and never loads image://icon.
Singleton {
    id: root

    readonly property var kinds: ({
            dir: ["folder", "󰉋"],
            unknown: ["text-x-generic", "󰈤"],
            text: ["text-x-generic", "󰉿"],
            code: ["text-x-generic", "󰅩"],
            config: ["text-x-generic", "󰅌"],
            dotfile: ["text-x-generic", "󰅌"],
            shell: ["text-x-script", "󰆍"],
            docker: ["text-dockerfile", "󰆍"],
            cmake: ["text-x-cmake", "󰅌"],
            desktop: ["application-x-desktop", "󰅌"],
            exec: ["application-x-executable", "󰅌"],
            lib: ["application-x-sharedlib", "󰅌"],
            html: ["text-html", "󰌝"],
            css: ["text-css", "󰌜"],
            javascript: ["application-x-javascript", "󰌞"],
            typescript: ["", "󰛦"],
            json: ["application-json", "󰘦"],
            xml: ["text-xml", "󰗀"],
            yaml: ["", "󰗀"],
            markdown: ["text-x-markdown", "󰉿"],
            csv: ["text-csv", "󰘚"],
            sql: ["", "󰘚"],
            c: ["text-x-csrc", "󰙱"],
            header: ["text-x-chdr", "󰙱"],
            cpp: ["text-x-c++src", "󰙲"],
            cppHeader: ["text-x-c++hdr", "󰙲"],
            csharp: ["text-x-csharp", "󰙱"],
            java: ["application-x-java", "󰬷"],
            jar: ["application-x-java-archive", "󰬷"],
            kotlin: ["text-x-kotlin", "󰬷"],
            swift: ["", "󰅌"],
            go: ["text-x-go", "󰟓"],
            rust: ["text-rust", "󱘗"],
            python: ["text-x-python", "󰌠"],
            pythonBytecode: ["application-x-python-bytecode", "󰌠"],
            ruby: ["application-x-ruby", "󰢱"],
            perl: ["application-x-perl", "󰢱"],
            php: ["application-x-php", "󰌟"],
            lua: ["text-x-lua", "󰢱"],
            nix: ["", "󱄅"],
            r: ["text-x-r", "󰅌"],
            scala: ["text-x-scala", "󰅌"],
            haskell: ["text-x-haskell", "󰅌"],
            pascal: ["text-x-pascal", "󰅌"],
            tcl: ["text-x-tcl", "󰅌"],
            qml: ["text-x-qml", "󰅌"],
            gdscript: ["application-x-gdscript", "󰅌"],
            tex: ["text-x-tex", "󰈙"],
            patch: ["text-x-patch", "󰅌"],
            po: ["text-x-po", "󰅌"],
            image: ["image-x-generic", "󰋩"],
            imagePng: ["image-png", "󰋩"],
            imageJpeg: ["image-jpeg", "󰋩"],
            imageGif: ["image-gif", "󰋩"],
            imageBmp: ["image-bmp", "󰋩"],
            imageTiff: ["image-tiff", "󰋩"],
            imageIco: ["image-x-ico", "󰋩"],
            imagePsd: ["image-x-psd", "󰋩"],
            imageXcf: ["image-x-xcf", "󰋩"],
            audio: ["audio-x-generic", "󰎈"],
            audioMpeg: ["audio-x-mpeg", "󰎈"],
            audioWav: ["audio-x-wav", "󰎈"],
            audioFlac: ["audio-x-flac", "󰎈"],
            audioMidi: ["audio-midi", "󰎈"],
            video: ["video-x-generic", "󰕧"],
            videoMp4: ["video-mp4", "󰕧"],
            videoWebm: ["video-webm", "󰕧"],
            videoMkv: ["video-x-matroska", "󰕧"],
            videoWmv: ["video-x-wmv", "󰕧"],
            archive: ["package-x-generic", "󰗄"],
            zip: ["application-zip", "󰗄"],
            tar: ["application-x-tar", "󰗄"],
            tarGz: ["application-x-compressed-tar", "󰗄"],
            gzip: ["application-x-gzip", "󰗄"],
            bzip: ["application-x-bzip-compressed-tar", "󰗄"],
            xz: ["application-x-lzma-compressed-tar", "󰗄"],
            iso: ["application-x-cd-image", "󰗄"],
            deb: ["application-x-deb", "󰗄"],
            rpm: ["application-x-rpm", "󰗄"],
            apk: ["android-package-archive", "󰗄"],
            appimage: ["application-vnd.appimage", "󰅌"],
            torrent: ["application-x-bittorrent", "󰗄"],
            pdf: ["application-pdf", "󰈦"],
            doc: ["application-msword", "󰈙"],
            odt: ["x-office-document", "󰈙"],
            sheet: ["x-office-spreadsheet", "󰈙"],
            slides: ["x-office-presentation", "󰈙"],
            ebook: ["application-epub+zip", "󰈦"],
            font: ["application-x-font-ttf", "󰅌"],
            fontOtf: ["application-x-font-otf", "󰅌"],
            cert: ["application-certificate", "󰅌"],
            key: ["application-pgp-encrypted", "󰅌"]
        })

    // Simple (final) extension -> kind. Keys are lowercase, without the dot.
    readonly property var extensions: ({
            "c": "c",
            "h": "header",
            "cc": "cpp",
            "cpp": "cpp",
            "cxx": "cpp",
            "c++": "cpp",
            "hpp": "cppHeader",
            "hxx": "cppHeader",
            "hh": "cppHeader",
            "h++": "cppHeader",
            "m": "c",
            "mm": "cpp",
            "cs": "csharp",
            "java": "java",
            "class": "java",
            "jar": "jar",
            "war": "jar",
            "ear": "jar",
            "kt": "kotlin",
            "kts": "kotlin",
            "swift": "swift",
            "go": "go",
            "rs": "rust",
            "py": "python",
            "pyw": "python",
            "pyx": "python",
            "ipynb": "python",
            "pyc": "pythonBytecode",
            "pyo": "pythonBytecode",
            "rb": "ruby",
            "rake": "ruby",
            "gemspec": "ruby",
            "php": "php",
            "phtml": "php",
            "pl": "perl",
            "pm": "perl",
            "lua": "lua",
            "sh": "shell",
            "bash": "shell",
            "zsh": "shell",
            "fish": "shell",
            "ksh": "shell",
            "ps1": "shell",
            "bat": "shell",
            "cmd": "shell",
            "js": "javascript",
            "mjs": "javascript",
            "cjs": "javascript",
            "jsx": "javascript",
            "ts": "typescript",
            "tsx": "typescript",
            "mts": "typescript",
            "cts": "typescript",
            "html": "html",
            "htm": "html",
            "xhtml": "html",
            "vue": "html",
            "svelte": "html",
            "css": "css",
            "scss": "css",
            "sass": "css",
            "less": "css",
            "styl": "css",
            "json": "json",
            "jsonc": "json",
            "json5": "json",
            "jsonl": "json",
            "xml": "xml",
            "xsl": "xml",
            "xsd": "xml",
            "plist": "xml",
            "yaml": "yaml",
            "yml": "yaml",
            "toml": "config",
            "ini": "config",
            "cfg": "config",
            "conf": "config",
            "properties": "config",
            "desktop": "desktop",
            "service": "config",
            "timer": "config",
            "env": "config",
            "mod": "config",
            "sum": "config",
            "lock": "config",
            "tf": "config",
            "tfvars": "config",
            "hcl": "config",
            "nix": "nix",
            "qml": "qml",
            "cmake": "cmake",
            "gd": "gdscript",
            "tres": "gdscript",
            "tscn": "gdscript",
            "r": "r",
            "scala": "scala",
            "hs": "haskell",
            "lhs": "haskell",
            "pas": "pascal",
            "pp": "pascal",
            "tcl": "tcl",
            "ex": "code",
            "exs": "code",
            "erl": "code",
            "hrl": "code",
            "dart": "code",
            "nim": "code",
            "zig": "code",
            "v": "code",
            "sol": "code",
            "proto": "code",
            "graphql": "code",
            "gql": "code",
            "asm": "code",
            "s": "code",
            "vb": "code",
            "groovy": "code",
            "gradle": "code",
            "md": "markdown",
            "markdown": "markdown",
            "mdx": "markdown",
            "rst": "text",
            "adoc": "text",
            "txt": "text",
            "text": "text",
            "log": "text",
            "me": "text",
            "nfo": "text",
            "csv": "csv",
            "tsv": "csv",
            "sql": "sql",
            "db": "sql",
            "sqlite": "sql",
            "sqlite3": "sql",
            "tex": "tex",
            "latex": "tex",
            "bib": "tex",
            "diff": "patch",
            "patch": "patch",
            "po": "po",
            "pot": "po",
            "pdf": "pdf",
            "doc": "doc",
            "docx": "doc",
            "odt": "odt",
            "rtf": "doc",
            "xls": "sheet",
            "xlsx": "sheet",
            "ods": "sheet",
            "ppt": "slides",
            "pptx": "slides",
            "odp": "slides",
            "epub": "ebook",
            "mobi": "ebook",
            "azw3": "ebook",
            "png": "imagePng",
            "jpg": "imageJpeg",
            "jpeg": "imageJpeg",
            "jpe": "imageJpeg",
            "gif": "imageGif",
            "bmp": "imageBmp",
            "tif": "imageTiff",
            "tiff": "imageTiff",
            "ico": "imageIco",
            "psd": "imagePsd",
            "xcf": "imageXcf",
            "ai": "imagePsd",
            "svg": "image",
            "webp": "image",
            "avif": "image",
            "heic": "image",
            "heif": "image",
            "raw": "image",
            "cr2": "image",
            "nef": "image",
            "mp3": "audioMpeg",
            "mpeg": "audioMpeg",
            "mpg": "audioMpeg",
            "m4a": "audio",
            "aac": "audio",
            "wav": "audioWav",
            "flac": "audioFlac",
            "ogg": "audio",
            "oga": "audio",
            "opus": "audio",
            "mid": "audioMidi",
            "midi": "audioMidi",
            "mp4": "videoMp4",
            "m4v": "video",
            "webm": "videoWebm",
            "mkv": "videoMkv",
            "avi": "video",
            "mov": "video",
            "wmv": "videoWmv",
            "flv": "video",
            "3gp": "video",
            "vob": "video",
            "zip": "zip",
            "7z": "archive",
            "rar": "archive",
            "tar": "tar",
            "gz": "gzip",
            "tgz": "tarGz",
            "bz2": "bzip",
            "tbz": "bzip",
            "tbz2": "bzip",
            "xz": "xz",
            "txz": "xz",
            "zst": "archive",
            "lz": "archive",
            "lzma": "archive",
            "cab": "archive",
            "iso": "iso",
            "img": "iso",
            "dmg": "iso",
            "vhd": "iso",
            "qcow2": "iso",
            "deb": "deb",
            "rpm": "rpm",
            "apk": "apk",
            "appimage": "appimage",
            "exe": "exec",
            "msi": "exec",
            "bin": "exec",
            "run": "exec",
            "out": "exec",
            "elf": "exec",
            "so": "lib",
            "dylib": "lib",
            "dll": "lib",
            "a": "lib",
            "o": "lib",
            "ttf": "font",
            "otf": "fontOtf",
            "woff": "font",
            "woff2": "font",
            "eot": "font",
            "torrent": "torrent",
            "pem": "key",
            "key": "key",
            "pub": "key",
            "asc": "key",
            "crt": "cert",
            "cer": "cert"
        })

    // Two-part suffixes, checked before the final extension.
    readonly property var compoundExtensions: ({
            "tar.gz": "tarGz",
            "tar.bz2": "bzip",
            "tar.xz": "xz",
            "tar.zst": "archive",
            "user.js": "javascript",
            "min.js": "javascript",
            "test.js": "javascript",
            "spec.js": "javascript",
            "d.ts": "typescript",
            "min.ts": "typescript",
            "test.ts": "typescript",
            "spec.ts": "typescript",
            "min.css": "css",
            "env.local": "config",
            "env.example": "config"
        })

    // Whole basenames (lowercased) that carry more meaning than their suffix.
    readonly property var dotfiles: ({
            ".bashrc": "shell",
            ".zshrc": "shell",
            ".profile": "shell",
            ".bash_profile": "shell",
            ".bash_logout": "shell",
            ".xinitrc": "shell",
            ".gitignore": "config",
            ".gitattributes": "config",
            ".gitconfig": "config",
            ".gitmodules": "config",
            ".env": "config",
            ".npmrc": "config",
            ".yarnrc": "config",
            ".editorconfig": "config",
            ".dockerignore": "docker",
            ".vimrc": "config",
            ".xresources": "config",
            ".inputrc": "config",
            ".curlrc": "config"
        })

    readonly property var basenames: ({
            "dockerfile": "docker",
            "makefile": "shell",
            "gnumakefile": "shell",
            "justfile": "shell",
            "rakefile": "ruby",
            "gemfile": "ruby",
            "jenkinsfile": "config",
            "license": "text",
            "licence": "text",
            "readme": "markdown",
            "changelog": "markdown",
            "authors": "text",
            "cmakelists.txt": "cmake",
            "go.mod": "config",
            "go.sum": "config",
            "cargo.toml": "config",
            "package.json": "json",
            "tsconfig.json": "json",
            "docker-compose.yml": "yaml"
        })

    function own(map, key) {
        return Object.prototype.hasOwnProperty.call(map, key) ? map[key] : undefined;
    }

    function classify(path, isDirectory) {
        if (!!isDirectory)
            return root.kinds.dir;

        if (path === undefined || path === null)
            return root.kinds.unknown;

        let p = String(path).trim();
        if (p.length === 0)
            return root.kinds.unknown;

        if (p.startsWith("file://")) {
            p = p.substring(7);
            try {
                p = decodeURIComponent(p);
            } catch (e) {}
        }

        const query = p.search(/[?#]/);
        if (query >= 0)
            p = p.substring(0, query);

        p = p.replace(/\\/g, "/");
        const trailingSlash = p.endsWith("/");
        while (p.endsWith("/"))
            p = p.substring(0, p.length - 1);

        if (trailingSlash)
            return root.kinds.dir;

        const slash = p.lastIndexOf("/");
        const name = (slash >= 0 ? p.substring(slash + 1) : p).toLowerCase();
        if (name.length === 0 || name === "." || name === "..")
            return root.kinds.unknown;

        const parts = name.split(".");
        const ext = parts.length > 1 ? parts[parts.length - 1] : "";
        const compound = parts.length > 2 ? parts[parts.length - 2] + "." + ext : "";

        let key = root.own(root.compoundExtensions, compound);
        if (!key)
            key = root.own(root.dotfiles, name);
        if (!key)
            key = root.own(root.basenames, name);
        if (!key)
            key = root.own(root.extensions, ext);
        if (!key && name.startsWith("."))
            key = "dotfile";

        const kind = root.own(root.kinds, key);
        return kind || root.kinds.unknown;
    }

    // Material icon font glyph for omnibox file rows.
    function glyph(path, isDirectory) {
        const kind = root.classify(path, isDirectory);
        return typeof kind[1] === "string" ? kind[1] : "󰈤";
    }
}
