import QtQuick

// Poller: refreshes only registered adapters and prevents overlapping polls.
Item {
    id: root
    visible: false
    width: 0
    height: 0

    property var config
    property bool cardOpen: false
    property var adapters: []
    property var inFlight: ({})

    Timer {
        id: pollTimer
        interval: root.cardOpen
            ? (root.config && root.config.config ? root.config.config.ui.poll_interval_open_ms : 2500)
            : (root.config && root.config.config ? root.config.config.ui.poll_interval_closed_ms : 10000)
        repeat: true
        running: true
        onTriggered: root.refreshAll()
    }

    function setCardOpen(open) {
        root.cardOpen = open
        if (open) root.refreshAll()
    }

    function registerAdapter(adapter) {
        if (adapter && root.adapters.indexOf(adapter) === -1)
            root.adapters = root.adapters.concat([adapter])
    }

    function refreshAll() {
        for (var i = 0; i < root.adapters.length; i++) {
            (function(adapter) {
                if (!adapter || typeof adapter.refresh !== "function" || root.inFlight[adapter.id] || adapter.actionBusy) return
                var next = Object.assign({}, root.inFlight)
                next[adapter.id] = true
                root.inFlight = next
                var finish = function() {
                    var updated = Object.assign({}, root.inFlight)
                    updated[adapter.id] = false
                    root.inFlight = updated
                }
                try {
                    var request = adapter.refresh()
                    if (request && typeof request.finally === "function") request.finally(finish)
                    else finish()
                } catch (error) {
                    finish()
                    console.warn("Poller: refresh failed for " + adapter.id + ":", error)
                }
            })(root.adapters[i])
        }
    }
}
