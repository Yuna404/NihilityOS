pragma Singleton
import QtQuick

// The gradients, from dark to light. The bar of the installer takes the one of the chosen graphics card.
QtObject {
    readonly property var gradients: ({
        "nvidia": ["#3f7a00", "#76b900", "#c4ff4d"],
        "amd": ["#8f0f14", "#ed1c24", "#ff8a4c"],
        "intel": ["#00407a", "#0071c5", "#2fd3ff"],
        "other": ["#6d28d9", "#c026d3", "#ff4769"],
        "windows": ["#0b3a63", "#1c86d8", "#74cdff"],
        "linux": ["#6b3d05", "#d98a1c", "#ffd07a"],
        "files": ["#2a3357", "#5a6aa8", "#b4c0f0"],
        "empty": ["#15463a", "#2f9e78", "#7fe0b8"]
    })
    function stops(card) { return gradients[card] ?? gradients["other"]; }
    // What a disk or a partition holds, as the name of a gradient.
    function content(disk) { return disk.windows ? "windows" : disk.linux ? "linux" : disk.parts.length > 0 || disk.files ? "files" : "empty"; }
    function system(type) { return ["ntfs", "BitLocker"].includes(type) ? "windows" : ["btrfs", "ext4", "xfs", "f2fs", "crypto_LUKS", "LVM2_member"].includes(type) ? "linux" : "files"; }
}
