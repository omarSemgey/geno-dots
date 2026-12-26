// Contract:
//   in  { requestId: number, query: string,
//         tracks: [{ index: number, title: string, artist: string }] }
//   out { requestId: number, ids: number[] }
// Pure CPU work only: no I/O, no QML types. The service maps ids back to tracks.
WorkerScript.onMessage = function(message) {
    if (!message || !message.tracks)
        return;

    const query = String(message.query || "").trim().toLowerCase();
    const tracks = message.tracks;
    const ids = [];

    for (let i = 0; i < tracks.length; i++) {
        const track = tracks[i];
        const haystack = ((track.title || "") + " " + (track.artist || "")).toLowerCase();

        if (!query || haystack.indexOf(query) !== -1)
            ids.push(track.index);
    }

    WorkerScript.sendMessage({ requestId: message.requestId, ids: ids });
};
