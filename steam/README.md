# Shipping Chain Gain to Steam

1. `.\build_steam.ps1` builds `steam_build\content\windows\` (fused `ChainGain.exe` + LOVE DLLs, no console, no dev files).
2. Launch `steam_build\content\windows\ChainGain.exe` once and play a drive.
3. In Steamworks App Admin, note your **App ID** and the **Windows depot ID**; put them in
   `steam\app_build.vdf` and `steam\depot_build_windows.vdf` (replace `YOUR_APP_ID` / `YOUR_DEPOT_ID`).
4. `.\upload_steam.ps1 -Username <your-steam-login>` uploads and sets the `beta` branch live.
   (Set the branch password / visibility on the Steamworks "Builds" page.)
5. Launch options (Steamworks > Installation > General): executable `ChainGain.exe`, OS Windows 64-bit.

Notes
- `steam_appid.txt` in the repo (480 = Spacewar) is for local Steamworks testing only and is never packaged.
- Steam achievements / cloud saves need the `luasteam` binary next to the exe; without it the game runs in
  mock mode and is fully playable.
- Player saves live in `%APPDATA%\LOVE\ChainGain\`.
- To embed the exe icon, install `rcedit` and drop a `steam\ChainGain.ico`; `build_steam.ps1` picks it up automatically.
- Developer switches: run `ChainGain.exe --dev` for the F9 auto-play bot; `lovec.exe . headless` from the source
  folder runs the balance simulation.
