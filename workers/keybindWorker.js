// Keybind parsing + filtering worker. The file is parsed once at startup and
// the parsed bindings stay here, so filtering never parses/re-walks in QML.
//
// Message contracts:
//   { type: "parse", data: string, model: ListModel }
//   { type: "filter", query: string, model: ListModel }
//
// Replies: { type: "parsed", count, binds } / { type: "filtered", count, query }

let binds = []

function parse(data) {
    const lines = String(data ?? "").split("\n")
    const variables = {}
    const parsed = []

    for (const line of lines) {
        const variable = line.match(/local\s+(\w+)\s*=\s*"([^"]+)"/)
        if (variable)
            variables[variable[1]] = variable[2]
    }

    for (const line of lines) {
        // The key may be a string or built from variables: mainMod .. " + Q"
        const match = line.match(/^\s*hl\.bind\(\s*((?:"[^"]*"|'[^']*'|\w+)(?:\s*\.\.\s*(?:"[^"]*"|'[^']*'|\w+))*)\s*,[\s\S]*?description\s*=\s*(?:"([^"]+)"|'([^']+)')/)
        if (match) {
            const key = match[1].match(/"[^"]*"|'[^']*'|\w+/g).map(part => /^["']/.test(part) ? part.slice(1, -1) : variables[part] ?? part).join("")
            parsed.push({
                key: key,
                description: match[2] ?? match[3],
                line: line
            })
        }
    }

    return { variables: variables, parsed: parsed }
}

function fillModel(items, model) {
    if (!model)
        return
    model.clear()
    for (const item of items)
        model.append({ key: item.key, description: item.description, line: item.line })
    model.sync()
}

WorkerScript.onMessage = function(message) {
    if (!message)
        return

    if (message.type === "parse") {
        const result = parse(message.data)
        binds = result.parsed
        fillModel(binds, message.model)
        WorkerScript.sendMessage({
            type: "parsed",
            count: binds.length,
            variables: result.variables,
            binds: binds
        })
        return
    }

    if (message.type === "filter") {
        const q = String(message.query ?? "").trim().toLowerCase()
        const matches = !q ? binds : binds.filter(item =>
            String(item.key).toLowerCase().includes(q)
            || String(item.description).toLowerCase().includes(q))
        fillModel(matches, message.model)
        WorkerScript.sendMessage({ type: "filtered", count: matches.length, query: message.query ?? "" })
    }
}
