import QtQuick

// Poller: manages refresh cadence for adapters (2-3s open, 10s closed)

Item {
    id: root
    visible: false
    width: 0
    height: 0

    // Injected config
    property var config

    property bool cardOpen: false
    property var adapters: []

    property Timer openTimer: Timer {
        interval: config ? config.config.ui.poll_interval_open_ms : 2500
        repeat: true
        running: root.cardOpen
        onTriggered: root.refreshAll()
    }

    property Timer closedTimer: Timer {
        interval: config ? config.config.ui.poll_interval_closed_ms : 10000
        repeat: true
        running: !root.cardOpen
        onTriggered: root.refreshAll()
    }

    property var inFlight: ({})

    function setCardOpen(open) {
        root.cardOpen = open
        openTimer.running = open
        closedTimer.running = !open
        if (open) root.refreshAll()
    }

    function registerAdapter(adapter) {
        if (root.adapters.indexOf(adapter) === -1) {
            root.adapters.push(adapter)
        }
    }

    function refreshAll() {
        for (var i = 0; i < root.adapters.length; i++) {
            var adapter = root.adapters[i]
            if (adapter && typeof adapter.refresh === "function" && !root.inFlight[adapter.id]) {
                root.inFlight[adapter.id] = true
                var promise = adapter.refresh()
                if (promise && typeof promise.then === "function") {
                    promise.then(function() { root.inFlight[adapter.id] = false })
                    promise.catch(function() { root.inFlight[adapter.id] = false })
                } else {
                    root.inFlight[adapter.id] = false
                }
            }
        }
    }

    function updateIntervals(openMs, closedMs) {
        openTimer.interval = openMs
        closedTimer.interval = closedMs
    }
}