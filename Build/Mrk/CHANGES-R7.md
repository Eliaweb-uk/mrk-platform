# MRK Platform 10.4.1.7 (R7): old application copies leave the memory after a restart

One file changed: `DNN Platform/Library/Services/Scheduling/Scheduler.cs`. The database and the settings are the same as in 10.4.1.6.

## Fixed
- **Memory after a restart.** When a site restarted within the first minute after its start (for example several installs in a row), the scheduler thread of the old application took the stop signal for an error and slept 10 more minutes. The old application stayed in memory for that time. The thread now ends at once.
- **Faster stop.** The scheduler's waits (10 seconds between checks, 10 minutes after an error) end when the application shuts down.
- **Request mode.** Stopping no longer waits up to two minutes for a status that this mode never sets.

Scheduled jobs, their retries and the 10-minute pause after a scheduler error work as before.

## Upgrading
Sites on 10.4.1.6 need only the PanelUpdate package. The site restarts once. The five package types are the same as before.

## Correction of the PanelUpdate package (2026-12-24)
Only `PanelUpdate.zip` changed; the DLLs and the other files in it are the same bytes.
- **Fault:** the package said version 10.4.1, the version every 10.4.1.x site already has. The Extensions panel repairs in that case and was not affected. An installer that does not set `RepairInstall` skipped the whole package and still answered "OK".
- **Fix:** the package version is now 10.4.1.7, and the platform's own DLLs are copied by a File component as well. Every install route now replaces the files. The three Microsoft Web API DLLs keep DNN's version check.
- **Test:** `run-panelupdate-live-state-qa.ps1` starts from a site that already took an earlier PanelUpdate.
