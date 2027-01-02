#Requires -RunAsAdministrator

#===================================================================================
# LABADMIN SCRIPT SERVER AGENT INSTALL FOR WINDOWS
#         FILE: install.ps1
#  DESCRIPTION: Labadmin script server client agent install for Windows hosts
#
#       AUTHOR: Leonardo Marco (labadmin@leonardomarco.com)
#	   LICENSE: GNU General Public License v3.0
#      VERSION: 2027.01.01
#      CREATED: 2022.06.28
#=================================================================================== 


#===============================================================================
#  GLOBAL CONFIG VARIABLES
#===============================================================================
$current_dir=$PSScriptRoot
$install_dir="${ENV:ProgramFiles}\labadmin\lss-agent"
$conf_dir="${install_dir}\conf"
$agent_data="${ENV:ALLUSERSPROFILE}\labadmin\lss-agent"
$agent_file="${install_dir}\lss-agent.ps1"
$agent_user="labadmin"


#===============================================================================
#  CHECK CREDENTIALS
#===============================================================================
# Run as admin (#Requires not found when load install from URL)
if(!((New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))) {
	Write-Error "Must exec as Administrator"
	exit 1
}


#===============================================================================
#  COPY REPOSITORY
#===============================================================================
Write-Host "Installing directory $install_dir" -ForegroundColor Green
if ($current_dir -ne $install_dir) {
    if (Test-Path -LiteralPath $install_dir) {
        Remove-Item -LiteralPath $install_dir -Recurse -Force -ErrorAction Stop
    }
    Copy-Item -LiteralPath $current_dir -Destination $install_dir -Recurse -Force -ErrorAction Stop
} else {
    Write-Host "Labadmin installation directory matches install dir (using it)"
}

if (-not (Test-Path ("${agent_data}\log.txt"))) { New-Item -ItemType File -Path ("${agent_data}\log.txt") -Force }

$err=$false
if(!(Test-Path -LiteralPath "${conf_dir}\lss-agent.conf.ps1")) {
	Write-Host "`nERROR: Agent config file not found" -ForegroundColor Red
	Write-Host "  * Creating custom config file: ${conf_dir}\lss-agent.conf.ps1"
	Write-Host "  * Edit config file: ${conf_dir}\lss-agent.conf.ps1 and exec install again"
	Copy-Item -LiteralPath "${install_dir}\templates\lss-agent.conf.ps1" -Destination $conf_dir -Recurse -Force -ErrorAction Stop
	$err=$true
} else {
	Write-Host "`nAgent config file found" -ForegroundColor Green
}

if(!(Test-Path -LiteralPath "${conf_dir}\id_lss-agent.pk")) {
	Write-Host "`nERROR: LSS SSH private key NOT found" -ForegroundColor Red
	Write-Host "Copy LSS server SSH private key to: ${conf_dir}\id_lss-agent.pk and exec install again"
	$err=$true
} else {
	Write-Host "`nLSS SSH private key found" -ForegroundColor Green
}

if($err) { exit 1 }

# Set install dir permissions
Write-Host "`nSetting install dir permissions to $install_dir" -ForegroundColor Green
$pk_file="${install_dir}\conf\id_lss-agent.pk"
$admins = [System.Security.Principal.SecurityIdentifier]::new("S-1-5-32-544")
$system = [System.Security.Principal.SecurityIdentifier]::new("S-1-5-18")
$acl=Get-Acl -LiteralPath $install_dir
$acl.SetAccessRuleProtection($true, $false)
$acl.Access | ForEach-Object { $acl.RemoveAccessRule($_) }
$acl.SetOwner($admins)
foreach ($sid in @($admins, $system)) {$acl.SetAccessRule([System.Security.AccessControl.FileSystemAccessRule]::new($sid, "FullControl","ContainerInherit,ObjectInherit","None", "Allow"))}
Set-Acl -LiteralPath $install_dir -AclObject $acl
icacls "${install_dir}\*" /reset /T /Q
icacls ${install_dir} /setowner "*S-1-5-32-544" /T /Q


#===============================================================================
#  INSTALL POSH-SSH
#===============================================================================
Write-Host "`nInstalling Posh-SSH module" -ForegroundColor Green
if (!(Get-Module -Name Posh-SSH -ListAvailable | Where-Object { $_.ModuleBase -like "$env:ProgramFiles\WindowsPowerShell\Modules\*" })) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Install-Module -Name Posh-SSH -Scope AllUsers -Force -ErrorAction Stop
} else { Write-Host "Posh-SSH already installed" }


#===============================================================================
#  CREATE SCHEDULED TASK
#===============================================================================
Write-Host "`nRegistering scheduled task" -ForegroundColor Green
$action = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -Argument "-NoProfile -NonInteractive -File `"$agent_file`"" ` -WorkingDirectory $agent_path
$trigger = New-ScheduledTaskTrigger -AtStartup
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet -RunOnlyIfNetworkAvailable -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName "lss-agent" -Description "Labadmin Script Server Agent" Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
