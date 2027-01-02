# Labadmin Script Server Agent for WINDOWS
Host agent service to connect to [Labadmin Script Server](https://github.com/leomarcov/labadmin-script_server)

## Install
```powershell
# Install GIT:
winget install --id Git.Git -e

# Clone project:
git -c credential.helper= clone --depth 1 https://github.com/leomarcov/lss-agent_windows "C:\Program Files\labadmin\lss-agent"

# Exec install:
& 'C:\Program Files\labadmin\lss-agent\install.ps1'

```



## Uninstall
```powershell
& 'C:\Program Files\labadmin\lss-agent\uninstall.ps1'
```
