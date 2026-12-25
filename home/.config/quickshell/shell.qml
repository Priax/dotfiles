import QtQuick
import Quickshell
import Quickshell.Io
import qs.panels
import qs.panels.appearance
import qs.services
import qs.widgets

ShellRoot {
    WidgetLayer {}

    BatteryAlert {}

    LevelPopup {
        id: levelPopup
    }

    LazyLoader {
        active: Desktop.appearanceOpen

        AppearancePanel {}
    }

    LazyLoader {
        active: Desktop.quickSettingsOpen

        QuickSettingsPanel {}
    }

    LazyLoader {
        active: Desktop.overviewOpen

        WorkspaceOverview {}
    }

    LazyLoader {
        active: Desktop.shortcutsOpen

        ShortcutsPanel {}
    }

    IpcHandler {
        target: "desktop"

        function toggleWidgets(): void {
            Desktop.saved.widgetsVisible = !Desktop.saved.widgetsVisible;
            Desktop.arranging = false;
        }

        function toggleArranging(): void {
            Desktop.arranging = !Desktop.arranging;
            Desktop.saved.widgetsVisible = true;
        }

        function toggleAppearance(): void {
            if (Desktop.appearanceOpen)
                Desktop.appearanceOpen = false;
            else
                Desktop.openAppearance("wallpapers");
        }

        function toggleQuickSettings(): void {
            Desktop.quickSettingsOpen = !Desktop.quickSettingsOpen;
        }

        function toggleOverview(): void {
            Desktop.overviewOpen = !Desktop.overviewOpen;
        }

        function toggleShortcuts(): void {
            Desktop.shortcutsOpen = !Desktop.shortcutsOpen;
        }

        function showBrightness(percentage: string): void {
            levelPopup.show(Icons.brightness, parseInt(percentage) / 100);
        }
    }
}
