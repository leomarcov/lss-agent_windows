# Labadmin Script Server Agent for WINDOWS
Host agent service to connect to [Labadmin Script Server](https://github.com/leomarcov/labadmin-script_server)

## Install
```powershell

```



## Uninstall
```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://raw.githubusercontent.com/leomarcov/labadmin-script_server_agent/main/windows/uninstall.ps1'))
```
