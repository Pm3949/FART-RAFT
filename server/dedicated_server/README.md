# FART RAFT Dedicated Server

## Quick Start (Headless Dedicated Server)
From the project root:
```powershell
.\server\dedicated_server\start_server.ps1 -Port 7777
```
Or directly with Godot:
```powershell
Godot_v4.7.2-stable_win64.exe --headless --path . -- --server --port=7777
```

## Two-Window Local Playtest (Host + Client on Same PC)
1. Launch Godot instance #1 -> **Multiplayer** -> **Host Room** -> copy the Room Code (or use `127.0.0.1`).
2. Launch Godot instance #2 -> **Multiplayer** -> enter `127.0.0.1` -> **Join**.
3. Both click **Ready Up**, then Host clicks **Start Match**.

## Playing Over Internet / Friends
* **Same Wi-Fi / LAN:** Share the Room Code shown in the Lobby.
* **Different Networks (Zero-Config):** Use Tailscale / Radmin VPN / ZeroTier and join the host's VPN IP.
* **Port Forwarding:** Forward **UDP port 7777** on the host/server router.
