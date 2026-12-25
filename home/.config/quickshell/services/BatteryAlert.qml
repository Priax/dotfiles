import QtQuick
import Quickshell
import Quickshell.Services.UPower

Scope {
    id: alert

    readonly property var battery: UPower.displayDevice
    readonly property int level: {
        if (!battery.isLaptopBattery || battery.state !== UPowerDeviceState.Discharging)
            return 0;
        if (battery.percentage <= 0.1)
            return 2;
        return battery.percentage <= 0.2 ? 1 : 0;
    }
    property int announcedLevel: 0

    function announce() {
        const critical = level === 2;
        const urgency = critical ? "--urgency=critical" : "--urgency=normal";
        const title = "Batterie faible";
        const remaining = Math.round(battery.percentage * 100);
        const message = `Il reste ${remaining} %` + (critical ? ", mise en veille à 3 %" : "");

        Quickshell.execDetached(["notify-send", "--app-name=Batterie", "--icon=battery-low", urgency, title, message]);
    }

    onLevelChanged: {
        if (level > announcedLevel)
            announce();
        announcedLevel = level;
    }
}
