# Desktop Component Dependency Map

```mermaid
flowchart TD
    Login["tty1 Console Login"] --> NiriSession["/usr/bin/niri-session"]
    NiriSession --> Niri["Niri Compositor"]
    
    subgraph SystemdUser ["systemd --user session"]
        Niri --> QuickShell["quickshell.service (Modesty Dynamic Island)"]
        Niri --> SkwdWall["skwd-walld.service (SKWD-Wall v2)"]
        SkwdWall --> SkwdRotate["skwd-transition-rotate.service"]
        SkwdWall --> SkwdPrep["skwd-prepare-missing.path/.service"]
        Niri --> Swayidle["swayidle.service (Power & Idle Manager)"]
        Niri --> Cliphist["cliphist.service (Clipboard Watcher)"]
        Niri --> Portals["xdg-desktop-portal (Luciole FileChooser + GNOME + GTK)"]
        Niri --> PipeWire["PipeWire + WirePlumber (51-disable-bt-autoswitch.conf)"]
    end
    
    QuickShell --> QMLModules["Modesty QML: Island, QuickSettings, Media, Lock, ShortcutReference, Switcher"]
    QuickShell --> IPC["Quickshell IPC Socket"]
    
    Niri -->|Mod+T| Kitty["Kitty Terminal (Glass + Neovim LazyVim)"]
    Niri -->|Mod+D| Fuzzel["Fuzzel Launcher (Glassmorphism)"]
    Niri -->|Mod+Alt+W / Mod+Ctrl+W| SkwdPickers["SKWD-Wall Slices / Radial Wheel"]
    Niri -->|Mod+Shift+Q| ForceQuit["niri-kill-focused-app"]
    Niri -->|Mod+A / Mod+Shift+/| IPC
    Niri -->|Super+Alt+L| LockScript["lock-session.sh"]
    
    LockScript --> IPC
    Swayidle --> InactivityManager["session-inactivity-manager"]
    InactivityManager --> LockScript
    InactivityManager --> Systemctl["systemctl suspend / poweroff"]
```
