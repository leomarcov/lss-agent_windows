#Requires -RunAsAdministrator

#===================================================================================
# LABADMIN SCRIPT SERVER AGENT INSTALL FOR WINDOWS
#         FILE: uninstall.ps1
#  DESCRIPTION: Labadmin script server client agent uninstall for Windows hosts
#
#       AUTHOR: Leonardo Marco (labadmin@leonardomarco.com)
#	   LICENSE: GNU General Public License v3.0
#      VERSION: 2024.11
#      CREATED: 2022.06.28
#=================================================================================== 


#===============================================================================
#  GLOBAL CONFIG VARIABLES
#===============================================================================
$agent_path="${ENV:ProgramFiles}\labadmin\lss-agent"
$agent_data="${ENV:ALLUSERSPROFILE}\labadmin\lss-agent"
$agent_file="${agent_path}\lss-agent.ps1"
$agent_user="labadmin"

#===============================================================================
#  CHECK CREDENTIALS
#===============================================================================
# Run as admin
if(!((New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))) {
	Write-Error "Must exec as Administrator"
	exit 1
}

#===============================================================================
#  REMOVE SCHEDULED TASK
#===============================================================================
Write-Host "`nRemoving scheduled job..." -ForegroundColor Green
if (Get-ScheduledTask -TaskName "lss-agent" -TaskPath "\" -ErrorAction SilentlyContinue) {
    Unregister-ScheduledTask -TaskName "lss-agent" -TaskPath "\" -Confirm:$false
}

#===============================================================================
#  REMOVE FILES
#===============================================================================
Write-Host "`nRemoving files on $agent_path and $agent_data ..." -ForegroundColor Green
foreach ($dir in @($agent_data, $agent_path)) {
    if (Test-Path -LiteralPath $dir) {
        Write-Host "`nRemoving files on $dir ..." -ForegroundColor Green
        Remove-Item -LiteralPath $dir -Recurse -Force
    }
}
