MD-80 EFB 1.0 for the Rotate MD-80 (X-Plane 12)
By Thorbjoern Schoenbeck (tristan2202 on X-Plane.org)
For flight simulation only. Free for non-commercial use, see LICENSE.txt.

YOU NEED
- AviTab
- AviTab Browser by rswilem: https://forums.x-plane.org/files/file/93812-avitab-browser-a-web-browser-addon-for-the-avitab-plugin/
- FlyWithLua NG+ 2.9 or newer
- Optional: simbrief_hub by hotbso, for the destination, planned runways and alternate: https://github.com/hotbso/simbrief_hub
- Optional for the Ground page: SimLoadManager, openSAM, BetterPushback. Buttons for anything that is not installed stay hidden.

INSTALL
1. Copy the whole md80_efb folder into
   X-Plane 12\Resources\plugins\FlyWithLua\Scripts\
   Keep the folder as it is, and do not move md80_efb.lua out of it.
2. Install AviTab Browser and start X-Plane once, so it creates config.ini in its plugin folder.
3. In that config.ini, change these two lines:
   homepage=file:///C:/YOUR/PATH/X-Plane%2012/Resources/plugins/FlyWithLua/Scripts/md80_efb/index.html
   (use forward slashes, and write spaces as %20)
   hide_addressbar=true
   Optional, for SimBrief on the tablet too: icon_4=send and url_4=https://dispatch.simbrief.com
   Optional, a button that returns to the EFB: icon_5=home and url_5= the same address as homepage
4. Restart X-Plane, load the MD-80 and open the browser in AviTab.

UPDATE
- Use SkunkCrafts Updater 4.2.7 or newer: it lists the EFB as "MD-80 EFB".
- Or download the new version and replace the folder. Keep your own theme.css if you changed it.

CHANGE FONTS OR COLOURS
- Edit theme.css. Nothing else needs to change, and updates leave this file alone.

USE
- "Get aircraft data" fills in airport, runway, weight, wind, OAT and QNH. Check the runway.
- The METAR under the results is X-Plane's report for the airport on the page. The wind that "Get aircraft data" fills in is the wind at the aircraft, so it can differ.
- Tap a row in the flap table to use that setting, or choose any dialed setting under Flaps. "Aircraft" follows the actual flap position.
- Set takeoff flaps before selecting V-speeds in the FMC. With flaps up, the FMC gives flaps 4 speeds.
- "Get ... from SimBrief" on the Landing page fills in destination, planned runway and METAR. In the air it also takes the current weight.
- Made a new SimBrief plan on the tablet? Return to the EFB and it is fetched automatically. For plans made elsewhere, tap the round arrow on the Landing page.
- After you set the V-speeds in the FMC, the page compares them with its own.
- Divert page, left: the SimBrief alternate with the planned route from your destination (needs simbrief_hub). Type the waypoints into the FMC, and choose SID, STAR and approach there.
- Divert page, right: the nearest civil airports with a METAR and a runway long enough at your present weight (at least 1,800 m, flaps 40, wet if it rains). Tap one to open it on the Landing page.
- Ground page: ground power, ground air, doors, jetway, pushback and SimLoadManager. The buttons work only on the ground while standing still. The aircraft may refuse some of them, for example with the engines running.
- Ground power and ground air show their state after you have used each button once. The script then remembers where to read it (found.txt).
- The jetway needs the beacon light off.
- You can also open index.html in a normal browser, for example on a second monitor.

IF IT DOES NOT WORK
- Blank page: open the same homepage address in Chrome. If it works there, the browser plugin blocks local files.
- "No sim data": check that state.js exists and changes every 2 seconds. If not, send Log.txt.
- Ground buttons do nothing: check Log.txt for "MD-80 EFB".

HOW THE GROUND BUTTONS WORK
- md80_efb.lua listens on 127.0.0.1, which only this PC can reach. It accepts only the button names listed in the script, together with a random key that changes with every start. It opens no connection to the internet.

SOURCES AND CREDITS
- V-speeds, Vref, retraction speeds: table in the Rotate MD-80 Pilot Handbook, copyright The Rotate Team, used with permission for non-commercial use
- V1 and VR correction (about +3 and +2 kt, more at high or hot airports): fitted to logged FMC speeds and two published airline examples
- Flap settings between 4, 11, 15 and 24 are interpolated
- Climb limits: read from published DC-9 Super 80 climb charts and scaled to the JT8D-219. The charts are not included.
- Runway needed for takeoff and landing: this tool's own physics estimate
- Inspiration: MD-80 Speed Cards by Graeme (Reflected Reality Simulations) and the Manager and Setup Sheet by Jorge Olmos. No data or files from either are included.
- Runways: OurAirports (public domain)
- Fonts: B612, SIL Open Font License 1.1 (see fonts\B612-OFL.txt)
- Works with AviTab, AviTab Browser and FlyWithLua NG+. None of them is included.
Not affiliated with or endorsed by Rotate, Boeing or SimBrief.
