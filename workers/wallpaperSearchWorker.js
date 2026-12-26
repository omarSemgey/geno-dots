// Contract:
//   in  { requestId: number, query: string,
//         entries: [{ name: string, path: string }] }
//   out { requestId: number, items: [{ name: string, path: string }] }
// Pure CPU work only: the folder model is read by the service, not here.
WorkerScript.onMessage = function(message) {
    if (!message || !message.entries)
        return;

    const query = String(message.query || "").trim().toLowerCase();
    const entries = message.entries;
    const items = [];

    for (let i = 0; i < entries.length; i++) {
        const entry = entries[i];

        if (!query || (entry.name || "").toLowerCase().indexOf(query) !== -1)
            items.push({ name: entry.name, path: entry.path });
    }

    WorkerScript.sendMessage({ requestId: message.requestId, items: items });
};
