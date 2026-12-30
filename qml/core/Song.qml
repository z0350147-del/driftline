pragma Singleton
import Quickshell
import Quickshell.Services.Mpris

// що грає. Якщо у файлі не записана назва (так буває у VLC), показуємо ім'я файлу, а коли й шляху нема, то сам плеєр
Singleton {
    function file(p) {
        const url = String(p?.metadata?.["xesam:url"] ?? "").replace(/[?#].*$/, "")
        let n = url.replace(/\/+$/, "").replace(/^.*\//, ""); try { n = decodeURIComponent(n) } catch (e) {}
        return n.replace(/\.[a-z0-9]{2,5}$/i, "").replace(/_/g, " ").trim()
    }
    // «Виконавець - Назва» в імені файлу
    function parts(p) { const m = file(p).match(/^(?:\d{1,3}[.\s-]+)?(.+?)\s+[-–—]\s+(.+)$/); return m ? [m[1], m[2]] : null }
    function title(p) { return p?.trackTitle || (p ? parts(p)?.[1] || file(p) || (p.playbackState !== MprisPlaybackState.Stopped ? p.identity : "") : "") || "" }
    function artist(p) { return p?.trackArtist || (p && !p.trackTitle && title(p) ? parts(p)?.[0] || (title(p) !== p.identity ? p.identity : "") : "") || "" }
}
